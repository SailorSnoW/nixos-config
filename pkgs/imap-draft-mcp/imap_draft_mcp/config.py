"""Configuration loading and secure password resolution for imap-draft-mcp."""

from __future__ import annotations

import ipaddress
import os
import stat
import subprocess
import tomllib
from dataclasses import dataclass
from email.utils import formataddr
from pathlib import Path
from typing import Literal

SecurityMode = Literal["ssl", "starttls", "none"]

DEFAULT_CONFIG_PATH = Path("~/.config/imap-draft-mcp/config.toml")
CONFIG_ENV_VAR = "IMAP_DRAFT_MCP_CONFIG"

EXAMPLE_CONFIG = """\
# Configuration for imap-draft-mcp (IMAP-only, draft-only — no SMTP / sending)
# Save as: ~/.config/imap-draft-mcp/config.toml (chmod 600)
#
# Store your Proton Mail Bridge password in GNOME Keyring (NixOS desktop with libsecret):
#   secret-tool store --label="Proton Bridge (imap-draft-mcp)" service imap-draft-mcp account proton
#
# On macOS (Keychain):
#   security add-generic-password -a "you@pm.me" -s "imap-draft-mcp-proton" -w
#   password_cmd = ["security", "find-generic-password", "-a", "you@pm.me", "-s", "imap-draft-mcp-proton", "-w"]

default_account = "proton"
# Optional: restrict attachment reads (drafts) & writes (downloads) to these directories.
# Defaults to your XDG Documents and Downloads/Téléchargements folders when omitted.
# allowed_attachment_dirs = ["~/Documents", "~/Téléchargements", "~/Downloads"]

[accounts.proton]
host = "127.0.0.1"
port = 1143
security = "starttls"          # Proton Mail Bridge default (or "ssl" if switched in Bridge settings)
tls_verify = false             # Allowed only on loopback; or set ca_file to your exported Bridge cert
# ca_file = "/home/snow/.config/protonmail/bridge-v3/cert.pem"
username = "you@pm.me"
from_address = "you@pm.me"     # Default sender address
from_name = "Your Name"        # Default display name (inherited by string aliases below)
password_cmd = ["secret-tool", "lookup", "service", "imap-draft-mcp", "account", "proton"]
# drafts_folder = "Drafts"     # Optional: auto-detected via IMAP \\Drafts if omitted

# Additional Proton addresses / aliases available on this Bridge account (Combined Mode).
# Replying in draft automatically picks the alias that received the original email;
# you can also select an alias by email address or by its optional `label`.
aliases = [
  "alias1@pm.me",
  { address = "pro@yourdomain.tld", name = "First Last", label = "pro" },
  { address = "contact@yourdomain.tld", name = "", label = "contact" },
]

# Tip: if you use Proton Bridge in Split Mode (separate password per address),
# define additional [accounts.<name>] sections instead of (or alongside) `aliases`.
"""


class ConfigError(ValueError):
    """Raised when configuration is missing, invalid, or insecure."""


def is_loopback_host(host: str) -> bool:
    """Return True if host refers strictly to the local loopback interface."""
    normalized = host.strip().lower()
    if normalized == "localhost":
        return True
    try:
        return ipaddress.ip_address(normalized).is_loopback
    except ValueError:
        return False


def _validate_email_field(value: object, context: str) -> str:
    if not isinstance(value, str) or not value.strip():
        raise ConfigError(f"{context} must be a non-empty string")
    cleaned = value.strip()
    if "\r" in cleaned or "\n" in cleaned:
        raise ConfigError(f"{context} must not contain CR or LF")
    if "@" not in cleaned:
        raise ConfigError(f"{context} must be a valid email address (got '{cleaned}')")
    return cleaned


@dataclass(frozen=True)
class Identity:
    """A configured sender identity (email address + optional display name & label)."""

    address: str
    name: str | None = None
    label: str | None = None

    def format_from(self) -> str:
        if self.name:
            return formataddr((self.name, self.address))
        return self.address


@dataclass(frozen=True)
class AccountConfig:
    """Single IMAP account configuration."""

    name: str
    host: str
    port: int
    security: SecurityMode
    tls_verify: bool
    ca_file: Path | None
    username: str
    from_address: str
    from_name: str | None
    drafts_folder: str | None
    timeout: float
    aliases: tuple[Identity, ...] = ()
    password_cmd: tuple[str, ...] | None = None
    password_file: Path | None = None
    password_env: str | None = None

    @property
    def default_identity(self) -> Identity:
        return Identity(address=self.from_address, name=self.from_name)

    def all_identities(self) -> tuple[Identity, ...]:
        """Return default sender identity followed by all configured aliases."""
        return (self.default_identity, *self.aliases)

    def own_addresses_lower(self) -> set[str]:
        """Return all lowercase email addresses belonging to this account."""
        return {
            self.username.lower(),
            self.from_address.lower(),
            *(alias.address.lower() for alias in self.aliases),
        }

    def resolve_identity(self, selector: str | None = None) -> Identity:
        """Resolve a sender identity by email address or alias label."""
        if selector is None or not selector.strip():
            return self.default_identity

        needle = selector.strip().lower()
        for identity in self.all_identities():
            if identity.address.lower() == needle:
                return identity
            if identity.label and identity.label.lower() == needle:
                return identity

        allowed = ", ".join(
            f"{id_.address} ({id_.label})" if id_.label else id_.address
            for id_ in self.all_identities()
        )
        raise ConfigError(
            f"Account '{self.name}': unknown sender address/alias '{selector}'. "
            f"Configured identities: {allowed}"
        )

    def resolve_password(self) -> str:
        """Resolve the IMAP password from command, file, or environment."""
        if self.password_cmd is not None:
            try:
                proc = subprocess.run(
                    list(self.password_cmd),
                    capture_output=True,
                    text=True,
                    check=True,
                    timeout=15,
                    shell=False,
                )
            except FileNotFoundError as exc:
                raise ConfigError(
                    f"Account '{self.name}': password_cmd executable not found: "
                    f"{self.password_cmd[0]}"
                ) from exc
            except subprocess.CalledProcessError as exc:
                stderr = exc.stderr.strip()
                detail = f": {stderr}" if stderr else ""
                raise ConfigError(
                    f"Account '{self.name}': password_cmd exited with code "
                    f"{exc.returncode}{detail}"
                ) from exc
            except subprocess.TimeoutExpired as exc:
                raise ConfigError(
                    f"Account '{self.name}': password_cmd timed out"
                ) from exc

            secret = proc.stdout.splitlines()[0] if proc.stdout else ""
            secret = secret.strip()
            if not secret:
                raise ConfigError(
                    f"Account '{self.name}': password_cmd returned empty output"
                )
            return secret

        if self.password_file is not None:
            path = self.password_file.expanduser()
            if not path.is_file():
                raise ConfigError(
                    f"Account '{self.name}': password_file does not exist: {path}"
                )
            mode = stat.S_IMODE(path.stat().st_mode)
            if mode & (stat.S_IRWXG | stat.S_IRWXO):
                raise ConfigError(
                    f"Account '{self.name}': password_file {path} has insecure "
                    f"permissions ({oct(mode)}); run 'chmod 600 {path}'"
                )
            secret = path.read_text(encoding="utf-8").strip()
            if not secret:
                raise ConfigError(
                    f"Account '{self.name}': password_file {path} is empty"
                )
            return secret

        if self.password_env is not None:
            secret = os.environ.get(self.password_env, "").strip()
            if not secret:
                raise ConfigError(
                    f"Account '{self.name}': environment variable "
                    f"'{self.password_env}' is unset or empty"
                )
            return secret

        raise ConfigError(f"Account '{self.name}': no password source configured")


@dataclass(frozen=True)
class AppConfig:
    """Top-level configuration containing all IMAP accounts."""

    accounts: dict[str, AccountConfig]
    default_account: str
    allowed_attachment_dirs: tuple[Path, ...] | None = None

    def get_account(self, name: str | None = None) -> AccountConfig:
        target = name or self.default_account
        if target not in self.accounts:
            available = ", ".join(sorted(self.accounts))
            raise ConfigError(
                f"Unknown account '{target}'. Available accounts: {available}"
            )
        return self.accounts[target]


def resolve_config_path(explicit_path: str | Path | None = None) -> Path:
    """Resolve configuration file path from CLI arg, env var, or default."""
    if explicit_path is not None:
        return Path(explicit_path).expanduser()
    env_path = os.environ.get(CONFIG_ENV_VAR)
    if env_path:
        return Path(env_path).expanduser()
    return DEFAULT_CONFIG_PATH.expanduser()


def _parse_aliases(
    account_name: str,
    raw_aliases: object,
    *,
    default_from: str,
    default_name: str | None,
) -> tuple[Identity, ...]:
    if raw_aliases is None:
        return ()
    if not isinstance(raw_aliases, list):
        raise ConfigError(f"Account '{account_name}': 'aliases' must be a list")

    seen_addresses = {default_from.lower()}
    seen_labels: set[str] = set()
    parsed: list[Identity] = []

    for idx, entry in enumerate(raw_aliases):
        ctx = f"Account '{account_name}': aliases[{idx}]"
        if isinstance(entry, str):
            address = _validate_email_field(entry, ctx)
            display_name = default_name
            label = None
        elif isinstance(entry, dict):
            address = _validate_email_field(entry.get("address"), f"{ctx}.address")

            if "name" in entry:
                raw_name = entry["name"]
                if not isinstance(raw_name, str):
                    raise ConfigError(f"{ctx}.name must be a string")
                if "\r" in raw_name or "\n" in raw_name:
                    raise ConfigError(f"{ctx}.name must not contain CR or LF")
                display_name = raw_name.strip() or None
            else:
                display_name = default_name

            raw_label = entry.get("label")
            if raw_label is not None:
                if not isinstance(raw_label, str) or not raw_label.strip():
                    raise ConfigError(f"{ctx}.label must be a non-empty string")
                label = raw_label.strip()
            else:
                label = None
        else:
            raise ConfigError(
                f"{ctx} must be an email string or a table {{ address = \"...\", ... }}"
            )

        addr_key = address.lower()
        if addr_key in seen_addresses:
            raise ConfigError(
                f"{ctx}: duplicate address '{address}' (already configured on this account)"
            )
        seen_addresses.add(addr_key)

        if label is not None:
            label_key = label.lower()
            if label_key in seen_labels:
                raise ConfigError(f"{ctx}: duplicate alias label '{label}'")
            seen_labels.add(label_key)

        parsed.append(Identity(address=address, name=display_name, label=label))

    return tuple(parsed)


def _parse_account(name: str, raw: object) -> AccountConfig:
    if not isinstance(raw, dict):
        raise ConfigError(f"Account '{name}' must be a TOML table")

    if "password" in raw:
        raise ConfigError(
            f"Account '{name}': plaintext 'password' in config.toml is forbidden. "
            "Use 'password_cmd', 'password_file', or 'password_env'."
        )

    host = raw.get("host")
    if not isinstance(host, str) or not host.strip():
        raise ConfigError(f"Account '{name}': 'host' must be a non-empty string")
    host = host.strip()

    security = raw.get("security", "ssl")
    if security not in ("ssl", "starttls", "none"):
        raise ConfigError(
            f"Account '{name}': 'security' must be 'ssl', 'starttls', or 'none'"
        )

    default_port = 993 if security == "ssl" else 143
    port = raw.get("port", default_port)
    if not isinstance(port, int) or isinstance(port, bool) or not (1 <= port <= 65535):
        raise ConfigError(f"Account '{name}': 'port' must be an integer (1-65535)")

    tls_verify = raw.get("tls_verify", True)
    if not isinstance(tls_verify, bool):
        raise ConfigError(f"Account '{name}': 'tls_verify' must be a boolean")

    loopback = is_loopback_host(host)
    if security == "none" and not loopback:
        raise ConfigError(
            f"Account '{name}': security='none' is only allowed on loopback hosts"
        )
    if not tls_verify and not loopback:
        raise ConfigError(
            f"Account '{name}': tls_verify=false is only allowed on loopback hosts "
            "(e.g. Proton Mail Bridge on 127.0.0.1)"
        )

    ca_file_raw = raw.get("ca_file")
    ca_file: Path | None = None
    if ca_file_raw is not None:
        if not isinstance(ca_file_raw, str) or not ca_file_raw.strip():
            raise ConfigError(f"Account '{name}': 'ca_file' must be a non-empty path")
        ca_file = Path(ca_file_raw).expanduser()

    username = raw.get("username")
    if not isinstance(username, str) or not username.strip():
        raise ConfigError(f"Account '{name}': 'username' must be a non-empty string")
    username = username.strip()

    from_address = _validate_email_field(
        raw.get("from_address", username),
        f"Account '{name}': 'from_address'",
    )

    from_name = raw.get("from_name")
    if from_name is not None:
        if not isinstance(from_name, str):
            raise ConfigError(f"Account '{name}': 'from_name' must be a string")
        if "\r" in from_name or "\n" in from_name:
            raise ConfigError(
                f"Account '{name}': 'from_name' must not contain CR or LF"
            )
        from_name = from_name.strip() or None

    aliases = _parse_aliases(
        name,
        raw.get("aliases"),
        default_from=from_address,
        default_name=from_name,
    )

    drafts_folder = raw.get("drafts_folder")
    if drafts_folder is not None:
        if not isinstance(drafts_folder, str) or not drafts_folder.strip():
            raise ConfigError(
                f"Account '{name}': 'drafts_folder' must be a non-empty string"
            )
        drafts_folder = drafts_folder.strip()

    timeout_raw = raw.get("timeout", 30)
    if (
        not isinstance(timeout_raw, (int, float))
        or isinstance(timeout_raw, bool)
        or timeout_raw <= 0
    ):
        raise ConfigError(f"Account '{name}': 'timeout' must be a positive number")

    password_sources = [
        k for k in ("password_cmd", "password_file", "password_env") if k in raw
    ]
    if len(password_sources) != 1:
        raise ConfigError(
            f"Account '{name}': specify exactly one of "
            "'password_cmd', 'password_file', or 'password_env'"
        )

    password_cmd: tuple[str, ...] | None = None
    password_file: Path | None = None
    password_env: str | None = None

    if "password_cmd" in raw:
        cmd_raw = raw["password_cmd"]
        if (
            not isinstance(cmd_raw, list)
            or not cmd_raw
            or not all(isinstance(part, str) and part for part in cmd_raw)
        ):
            raise ConfigError(
                f"Account '{name}': 'password_cmd' must be a non-empty list of strings"
            )
        password_cmd = tuple(cmd_raw)
    elif "password_file" in raw:
        pf_raw = raw["password_file"]
        if not isinstance(pf_raw, str) or not pf_raw.strip():
            raise ConfigError(
                f"Account '{name}': 'password_file' must be a non-empty path"
            )
        password_file = Path(pf_raw).expanduser()
    elif "password_env" in raw:
        pe_raw = raw["password_env"]
        if not isinstance(pe_raw, str) or not pe_raw.strip():
            raise ConfigError(
                f"Account '{name}': 'password_env' must be a non-empty variable name"
            )
        password_env = pe_raw.strip()

    return AccountConfig(
        name=name,
        host=host,
        port=port,
        security=security,
        tls_verify=tls_verify,
        ca_file=ca_file,
        username=username,
        from_address=from_address,
        from_name=from_name,
        drafts_folder=drafts_folder,
        timeout=float(timeout_raw),
        aliases=aliases,
        password_cmd=password_cmd,
        password_file=password_file,
        password_env=password_env,
    )


def load_config(path: str | Path | None = None) -> AppConfig:
    """Load and validate TOML configuration."""
    config_path = resolve_config_path(path)
    if not config_path.is_file():
        raise ConfigError(
            f"Configuration file not found: {config_path}. "
            "Run 'imap-draft-mcp --print-example-config' to generate a template."
        )

    try:
        raw = tomllib.loads(config_path.read_text(encoding="utf-8"))
    except tomllib.TOMLDecodeError as exc:
        raise ConfigError(f"Invalid TOML in {config_path}: {exc}") from exc

    accounts_raw = raw.get("accounts")
    if not isinstance(accounts_raw, dict) or not accounts_raw:
        raise ConfigError(
            f"{config_path}: must define at least one [accounts.<name>] section"
        )

    accounts = {
        name: _parse_account(name, cfg) for name, cfg in accounts_raw.items()
    }

    default_account = raw.get("default_account")
    if default_account is None:
        default_account = next(iter(accounts))
    elif not isinstance(default_account, str) or default_account not in accounts:
        raise ConfigError(
            f"{config_path}: default_account '{default_account}' is not defined in [accounts]"
        )

    allowed_dirs_raw = raw.get("allowed_attachment_dirs")
    allowed_attachment_dirs: tuple[Path, ...] | None = None
    if allowed_dirs_raw is not None:
        if (
            not isinstance(allowed_dirs_raw, list)
            or not allowed_dirs_raw
            or not all(isinstance(item, str) and item.strip() for item in allowed_dirs_raw)
        ):
            raise ConfigError(
                f"{config_path}: 'allowed_attachment_dirs' must be a non-empty list of directory paths"
            )
        allowed_attachment_dirs = tuple(
            Path(item.strip()).expanduser() for item in allowed_dirs_raw
        )

    return AppConfig(
        accounts=accounts,
        default_account=default_account,
        allowed_attachment_dirs=allowed_attachment_dirs,
    )
