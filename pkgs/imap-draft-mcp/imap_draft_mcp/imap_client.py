"""Pure-IMAP (read-only + draft append) email client.

Security design:
- Never uses SMTP and exposes no send, delete, move, or flag-mutation methods.
- Opens folders in read-only mode (EXAMINE / SELECT readonly=True) and uses
  BODY.PEEK[] so reading emails never marks unread messages as read.
- Only write operation is IMAP APPEND to the configured/detected Drafts folder
  with the (\\Draft \\Seen) flags.
"""

from __future__ import annotations

import base64
import datetime as dt
import email
import email.policy
import hashlib
import html
import imaplib
import mimetypes
import os
import re
import ssl
import stat
import time
from contextlib import contextmanager
from dataclasses import dataclass, field
from email.message import EmailMessage, Message
from email.utils import format_datetime, formataddr, getaddresses, make_msgid
from html.parser import HTMLParser
from pathlib import Path
from typing import Iterator

from .config import AccountConfig, Identity

IMAP_MONTHS = (
    "Jan",
    "Feb",
    "Mar",
    "Apr",
    "May",
    "Jun",
    "Jul",
    "Aug",
    "Sep",
    "Oct",
    "Nov",
    "Dec",
)

_LIST_LINE_RE = re.compile(
    rb'^\((?P<flags>[^)]*)\)\s+(?P<delim>"(?:\\.|[^"\\])*"|NIL)\s+(?P<name>.*)$'
)
_UID_RE = re.compile(rb"\bUID\s+(\d+)")
_SIZE_RE = re.compile(rb"\bRFC822\.SIZE\s+(\d+)")
_FLAGS_RE = re.compile(rb"\bFLAGS\s+\(([^)]*)\)")
_APPENDUID_RE = re.compile(rb"\[APPENDUID\s+\d+\s+(\d+)\]", re.IGNORECASE)
_RE_PREFIX_RE = re.compile(r"^\s*re\s*:", re.IGNORECASE)

# Proton Mail enforces a 25 MB attachment ceiling per message.
MAX_TOTAL_ATTACHMENT_BYTES = 25 * 1024 * 1024
MAX_DOWNLOAD_ATTACHMENT_BYTES = 50 * 1024 * 1024
DOWNLOAD_DIR_ENV_VAR = "IMAP_DRAFT_MCP_DOWNLOAD_DIR"
ALLOWED_ATTACHMENT_DIRS_ENV_VAR = "IMAP_DRAFT_MCP_ALLOWED_ATTACHMENT_DIRS"


class ImapClientError(RuntimeError):
    """Raised on IMAP protocol or connection errors."""


@dataclass(frozen=True)
class FolderInfo:
    name: str
    raw_name: str
    flags: list[str]
    delimiter: str | None


@dataclass(frozen=True)
class MessageSummary:
    uid: str
    folder: str
    account: str
    subject: str
    sender: str
    to: str
    cc: str
    date: str
    message_id: str
    unread: bool
    flags: list[str]
    size: int | None


@dataclass(frozen=True)
class AttachmentMeta:
    filename: str
    content_type: str
    size: int


@dataclass(frozen=True)
class DownloadedAttachment:
    account: str
    folder: str
    uid: str
    filename: str
    saved_path: str
    content_type: str
    size: int
    sha256: str


@dataclass(frozen=True)
class MessageDetail:
    uid: str
    folder: str
    account: str
    subject: str
    sender: str
    to: str
    cc: str
    reply_to: str
    date: str
    message_id: str
    in_reply_to: str
    references: str
    unread: bool
    flags: list[str]
    body_text: str
    body_source: str  # "text/plain", "text/html", or "empty"
    truncated: bool
    attachments: list[AttachmentMeta]
    delivered_to: str = ""


@dataclass(frozen=True)
class DraftResult:
    account: str
    drafts_folder: str
    draft_uid: str | None
    message_id: str
    from_header: str
    to: list[str]
    cc: list[str]
    subject: str
    in_reply_to: str | None = None
    attachments: list[AttachmentMeta] = field(default_factory=list)


def encode_imap_utf7(text: str) -> str:
    """Encode a Unicode mailbox name to RFC 3501 modified UTF-7."""
    out: list[str] = []
    non_ascii: list[str] = []

    def flush_non_ascii() -> None:
        if not non_ascii:
            return
        utf16 = "".join(non_ascii).encode("utf-16-be")
        b64 = base64.b64encode(utf16).decode("ascii").rstrip("=").replace("/", ",")
        out.append(f"&{b64}-")
        non_ascii.clear()

    for ch in text:
        code = ord(ch)
        if 0x20 <= code <= 0x7E:
            flush_non_ascii()
            out.append("&-" if ch == "&" else ch)
        else:
            non_ascii.append(ch)

    flush_non_ascii()
    return "".join(out)


def decode_imap_utf7(raw: str) -> str:
    """Decode an RFC 3501 modified UTF-7 mailbox name to Unicode."""
    out: list[str] = []
    i = 0
    n = len(raw)
    while i < n:
        ch = raw[i]
        if ch != "&":
            out.append(ch)
            i += 1
            continue
        end = raw.find("-", i + 1)
        if end == -1:
            out.append(raw[i:])
            break
        if end == i + 1:
            out.append("&")
        else:
            b64_part = raw[i + 1 : end].replace(",", "/")
            pad = (-len(b64_part)) % 4
            try:
                decoded = base64.b64decode(b64_part + ("=" * pad)).decode("utf-16-be")
                out.append(decoded)
            except Exception:
                out.append(raw[i : end + 1])
        i = end + 1
    return "".join(out)


def quote_imap_string(value: str) -> str:
    """Quote an ASCII string for IMAP protocol arguments."""
    if "\r" in value or "\n" in value:
        raise ImapClientError("IMAP argument must not contain CR or LF characters")
    escaped = value.replace("\\", "\\\\").replace('"', '\\"')
    return f'"{escaped}"'


def _sanitize_header_value(value: str, field_name: str) -> str:
    if "\r" in value or "\n" in value:
        raise ImapClientError(f"Header '{field_name}' must not contain CR or LF")
    return value.strip()


def format_imap_date(iso_date: str) -> str:
    """Convert YYYY-MM-DD to locale-independent IMAP DD-Mon-YYYY format."""
    try:
        parsed = dt.date.fromisoformat(iso_date.strip())
    except ValueError as exc:
        raise ImapClientError(
            f"Invalid date '{iso_date}': expected YYYY-MM-DD"
        ) from exc
    return f"{parsed.day:02d}-{IMAP_MONTHS[parsed.month - 1]}-{parsed.year:04d}"


class _HTMLToTextParser(HTMLParser):
    """Lightweight stdlib HTML-to-plain-text converter."""

    _BLOCK_TAGS = frozenset(
        {
            "p",
            "div",
            "br",
            "li",
            "tr",
            "h1",
            "h2",
            "h3",
            "h4",
            "h5",
            "h6",
            "blockquote",
            "hr",
            "section",
            "article",
        }
    )
    _SKIP_TAGS = frozenset({"script", "style", "head", "noscript"})

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self._chunks: list[str] = []
        self._skip_depth = 0
        self._href_stack: list[str | None] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        tag = tag.lower()
        if tag in self._SKIP_TAGS:
            self._skip_depth += 1
            return
        if self._skip_depth > 0:
            return
        if tag == "br":
            self._chunks.append("\n")
        elif tag == "li":
            self._chunks.append("\n- ")
        elif tag in self._BLOCK_TAGS:
            self._chunks.append("\n")
        elif tag == "a":
            href = dict(attrs).get("href")
            if href and href.startswith(("http://", "https://", "mailto:")):
                self._href_stack.append(href)
            else:
                self._href_stack.append(None)

    def handle_endtag(self, tag: str) -> None:
        tag = tag.lower()
        if tag in self._SKIP_TAGS and self._skip_depth > 0:
            self._skip_depth -= 1
            return
        if self._skip_depth > 0:
            return
        if tag == "a" and self._href_stack:
            href = self._href_stack.pop()
            if href:
                self._chunks.append(f" ({href})")
        elif tag in self._BLOCK_TAGS:
            self._chunks.append("\n")

    def handle_data(self, data: str) -> None:
        if self._skip_depth == 0:
            self._chunks.append(data)

    def get_text(self) -> str:
        raw = html.unescape("".join(self._chunks))
        lines = [re.sub(r"[ \t\r\f\v]+", " ", line).strip() for line in raw.splitlines()]
        collapsed: list[str] = []
        blank_run = 0
        for line in lines:
            if not line:
                blank_run += 1
                if blank_run <= 1 and collapsed:
                    collapsed.append("")
            else:
                blank_run = 0
                collapsed.append(line)
        return "\n".join(collapsed).strip()


def html_to_text(html_content: str) -> str:
    """Convert an HTML email body into clean readable plain text."""
    parser = _HTMLToTextParser()
    parser.feed(html_content)
    parser.close()
    return parser.get_text()


def _decode_part_payload(part: Message) -> str:
    payload = part.get_payload(decode=True)
    if payload is None:
        raw = part.get_payload()
        text = raw if isinstance(raw, str) else ""
    else:
        charset = part.get_content_charset() or "utf-8"
        text = ""
        for encoding in (charset, "utf-8", "latin-1"):
            try:
                text = payload.decode(encoding, errors="replace")
                break
            except LookupError:
                continue
        else:
            text = payload.decode("utf-8", errors="replace")
    return text.replace("\r\n", "\n").replace("\r", "\n")


def _collect_parts(
    part: Message,
    plain_parts: list[str],
    html_parts: list[str],
    attachments: list[tuple[AttachmentMeta, bytes]],
) -> None:
    disposition = (part.get_content_disposition() or "").lower()
    filename = part.get_filename()
    content_type = (part.get_content_type() or "application/octet-stream").lower()

    if content_type == "message/rfc822" and (disposition == "attachment" or filename):
        sub = part.get_payload()
        if isinstance(sub, list) and sub and isinstance(sub[0], Message):
            payload = sub[0].as_bytes(policy=email.policy.SMTP)
        else:
            payload = part.get_payload(decode=True) or b""
        attachments.append(
            (
                AttachmentMeta(
                    filename=filename or "message.eml",
                    content_type=content_type,
                    size=len(payload),
                ),
                payload,
            )
        )
        return

    if part.is_multipart():
        for sub in part.get_payload() or []:
            if isinstance(sub, Message):
                _collect_parts(sub, plain_parts, html_parts, attachments)
        return

    if disposition == "attachment" or (
        filename and content_type not in ("text/plain", "text/html")
    ):
        payload = part.get_payload(decode=True) or b""
        attachments.append(
            (
                AttachmentMeta(
                    filename=filename or "(unnamed)",
                    content_type=content_type,
                    size=len(payload),
                ),
                payload,
            )
        )
        return

    if content_type == "text/plain":
        text = _decode_part_payload(part).strip()
        if text:
            plain_parts.append(text)
    elif content_type == "text/html":
        text = _decode_part_payload(part).strip()
        if text:
            html_parts.append(text)


def extract_body_and_attachments_with_data(
    msg: Message,
) -> tuple[str, str, list[tuple[AttachmentMeta, bytes]]]:
    """Extract clean plain text body, source type, and attachment (meta, bytes) pairs."""
    plain_parts: list[str] = []
    html_parts: list[str] = []
    attachments: list[tuple[AttachmentMeta, bytes]] = []

    _collect_parts(msg, plain_parts, html_parts, attachments)

    if plain_parts:
        return "\n\n".join(plain_parts), "text/plain", attachments
    if html_parts:
        return html_to_text("\n\n".join(html_parts)), "text/html", attachments
    return "", "empty", attachments


def extract_body_and_attachments(
    msg: Message,
) -> tuple[str, str, list[AttachmentMeta]]:
    """Extract clean plain text body, source type, and attachment metadata."""
    body, source, with_data = extract_body_and_attachments_with_data(msg)
    return body, source, [meta for meta, _ in with_data]


def sanitize_attachment_filename(raw_name: str, fallback_index: int = 0) -> str:
    """Return a safe single-component filename (blocks path traversal & control chars)."""
    # Strip both POSIX and Windows directory components.
    leaf = raw_name.replace("\\", "/").rsplit("/", 1)[-1]
    # Remove control characters and leading dots (prevents hidden dotfiles / '..').
    cleaned = re.sub(r"[\x00-\x1f\x7f]", "", leaf).strip().lstrip(".")
    if not cleaned or cleaned in (".", ".."):
        return f"attachment-{fallback_index}"
    return cleaned


def resolve_default_download_dir() -> Path:
    """Resolve the default local directory for extracted email attachments."""
    env_dir = os.environ.get(DOWNLOAD_DIR_ENV_VAR)
    if env_dir and env_dir.strip():
        return Path(env_dir.strip()).expanduser()

    user_dirs = _read_xdg_user_dirs()
    if "XDG_DOWNLOAD_DIR" in user_dirs and user_dirs["XDG_DOWNLOAD_DIR"].is_dir():
        return user_dirs["XDG_DOWNLOAD_DIR"] / "mail-attachments"

    for dirname in ("Téléchargements", "Downloads"):
        candidate = Path.home() / dirname
        if candidate.is_dir():
            return candidate / "mail-attachments"

    return Path("~/.cache/imap-draft-mcp/attachments").expanduser()


def _read_xdg_user_dirs() -> dict[str, Path]:
    """Parse XDG user directory entries from ~/.config/user-dirs.dirs if available."""
    result: dict[str, Path] = {}
    user_dirs = Path("~/.config/user-dirs.dirs").expanduser()
    if not user_dirs.is_file():
        return result
    try:
        for line in user_dirs.read_text(encoding="utf-8", errors="replace").splitlines():
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, raw_val = line.split("=", 1)
            key = key.strip()
            val = raw_val.strip().strip('"').strip("'").replace("$HOME", str(Path.home()))
            if val:
                result[key] = Path(val).expanduser()
    except OSError:
        pass
    return result


def resolve_allowed_attachment_dirs(
    configured_dirs: tuple[Path, ...] | None = None,
) -> tuple[Path, ...]:
    """Return resolved directories allowed for attachment reads (drafts) and writes (downloads)."""
    candidates: list[Path] = []
    auto_discovered = False
    if configured_dirs is not None:
        candidates.extend(configured_dirs)
    else:
        env_raw = os.environ.get(ALLOWED_ATTACHMENT_DIRS_ENV_VAR, "").strip()
        if env_raw:
            candidates.extend(
                Path(part.strip()).expanduser()
                for part in env_raw.split(os.pathsep)
                if part.strip()
            )
        else:
            auto_discovered = True
            xdg = _read_xdg_user_dirs()
            for key in ("XDG_DOCUMENTS_DIR", "XDG_DOWNLOAD_DIR"):
                if key in xdg:
                    candidates.append(xdg[key])
            for dirname in ("Documents", "Téléchargements", "Downloads"):
                candidates.append(Path.home() / dirname)
            candidates.append(resolve_default_download_dir())

    home_resolved = Path.home().resolve()
    root_resolved = Path("/").resolve()
    resolved: list[Path] = []
    seen: set[Path] = set()
    for path in candidates:
        norm = path.expanduser().resolve()
        # Never silently allow all of $HOME or / via malformed/reset XDG user-dirs entries.
        if auto_discovered and norm in (home_resolved, root_resolved):
            continue
        if norm not in seen:
            seen.add(norm)
            resolved.append(norm)
    return tuple(resolved)


def _assert_path_in_allowed_dirs(
    resolved_path: Path,
    allowed_dirs: tuple[Path, ...],
    *,
    action: str,
) -> None:
    """Ensure resolved_path (after symlink resolution) lies inside an allowlisted directory."""
    if not allowed_dirs:
        raise ImapClientError(f"No allowed attachment directories configured for {action}")
    for allowed in allowed_dirs:
        if resolved_path == allowed or resolved_path.is_relative_to(allowed):
            return
    allowed_str = ", ".join(str(d) for d in allowed_dirs)
    raise ImapClientError(
        f"Blocked {action} outside allowed attachment directories: {resolved_path}. "
        f"Allowed directories: {allowed_str}"
    )


def _unique_destination(target_dir: Path, safe_name: str, *, overwrite: bool) -> Path:
    resolved_dir = target_dir.resolve()
    dest = (resolved_dir / safe_name).resolve()
    if dest.parent != resolved_dir:
        raise ImapClientError(f"Unsafe attachment destination path: {safe_name}")
    if overwrite or not dest.exists():
        return dest

    stem = Path(safe_name).stem or "attachment"
    suffix = Path(safe_name).suffix
    for counter in range(1, 10000):
        candidate = (resolved_dir / f"{stem}-{counter}{suffix}").resolve()
        if candidate.parent == resolved_dir and not candidate.exists():
            return candidate
    raise ImapClientError(f"Could not find unique filename for '{safe_name}'")


def _header_str(msg: Message, name: str) -> str:
    value = msg.get(name)
    return str(value).strip() if value is not None else ""


def _headers_joined(msg: Message, names: tuple[str, ...]) -> str:
    values: list[str] = []
    for name in names:
        for raw in msg.get_all(name, []):
            cleaned = str(raw).strip()
            if cleaned:
                values.append(cleaned)
    return ", ".join(values)


def _strip_plus_tag(addr: str) -> str:
    """Normalize local+tag@domain -> local@domain (lowercase)."""
    lowered = addr.strip().lower()
    if "@" not in lowered:
        return lowered
    local, domain = lowered.split("@", 1)
    if "+" in local:
        local = local.split("+", 1)[0]
    return f"{local}@{domain}"


def _build_ssl_context(account: AccountConfig) -> ssl.SSLContext:
    if not account.tls_verify:
        ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        ctx.check_hostname = False
        ctx.verify_mode = ssl.CERT_NONE
        return ctx
    if account.ca_file is not None:
        return ssl.create_default_context(cafile=str(account.ca_file))
    return ssl.create_default_context()


def _parse_list_response(items: list[object]) -> list[FolderInfo]:
    folders: list[FolderInfo] = []
    for item in items:
        if item is None:
            continue
        if isinstance(item, tuple) and len(item) == 2:
            head, literal = item
            if not isinstance(head, bytes) or not isinstance(literal, bytes):
                continue
            match = _LIST_LINE_RE.match(head)
            if not match:
                continue
            flags_raw = match.group("flags").decode("ascii", errors="replace").split()
            delim_raw = match.group("delim")
            raw_name = literal.decode("utf-8", errors="replace")
        elif isinstance(item, bytes):
            match = _LIST_LINE_RE.match(item)
            if not match:
                continue
            flags_raw = match.group("flags").decode("ascii", errors="replace").split()
            delim_raw = match.group("delim")
            name_bytes = match.group("name").strip()
            if name_bytes.startswith(b'"') and name_bytes.endswith(b'"'):
                name_bytes = (
                    name_bytes[1:-1].replace(b'\\"', b'"').replace(b"\\\\", b"\\")
                )
            raw_name = name_bytes.decode("utf-8", errors="replace")
        else:
            continue

        if delim_raw == b"NIL":
            delimiter = None
        else:
            delimiter = (
                delim_raw[1:-1]
                .replace(b'\\"', b'"')
                .replace(b"\\\\", b"\\")
                .decode("utf-8", errors="replace")
            )

        folders.append(
            FolderInfo(
                name=decode_imap_utf7(raw_name),
                raw_name=raw_name,
                flags=flags_raw,
                delimiter=delimiter,
            )
        )
    return folders


def _iter_fetch_entries(data: list[object]) -> Iterator[tuple[bytes, bytes]]:
    """Yield (combined_metadata_bytes, payload_bytes) from an imaplib FETCH response."""
    idx = 0
    total = len(data)
    while idx < total:
        item = data[idx]
        if isinstance(item, tuple) and len(item) == 2:
            meta, payload = item
            if isinstance(meta, bytes) and isinstance(payload, bytes):
                combined_meta = meta
                if idx + 1 < total and isinstance(data[idx + 1], bytes):
                    combined_meta = meta + b" " + data[idx + 1]
                    idx += 1
                yield combined_meta, payload
        idx += 1


def _parse_flags(meta: bytes) -> list[str]:
    match = _FLAGS_RE.search(meta)
    if not match:
        return []
    return [
        flag
        for flag in match.group(1).decode("ascii", errors="replace").split()
        if flag
    ]


def _dedupe_addresses(
    addresses: list[tuple[str, str]],
    *,
    exclude: set[str] | None = None,
) -> list[str]:
    seen: set[str] = set()
    excluded = {addr.lower() for addr in (exclude or set()) if addr}
    excluded_base = {_strip_plus_tag(addr) for addr in excluded}
    result: list[str] = []
    for display_name, email_addr in addresses:
        cleaned = email_addr.strip()
        if not cleaned:
            continue
        key = cleaned.lower()
        if key in excluded or _strip_plus_tag(key) in excluded_base or key in seen:
            continue
        seen.add(key)
        result.append(formataddr((display_name, cleaned)) if display_name else cleaned)
    return result


def select_reply_identity(
    account: AccountConfig,
    original: MessageDetail,
    explicit_from: str | None = None,
) -> Identity:
    """Pick the sender identity for a reply (explicit override or auto-detected alias)."""
    if explicit_from is not None and explicit_from.strip():
        return account.resolve_identity(explicit_from)

    identities = account.all_identities()
    by_exact = {identity.address.lower(): identity for identity in identities}
    by_base = {_strip_plus_tag(identity.address): identity for identity in identities}

    header_candidates = [original.to, original.cc, original.delivered_to]
    parsed_addrs = [
        email_addr.strip().lower()
        for header in header_candidates
        if header
        for _, email_addr in getaddresses([header])
        if email_addr.strip()
    ]

    for addr in parsed_addrs:
        if addr in by_exact:
            return by_exact[addr]

    for addr in parsed_addrs:
        base = _strip_plus_tag(addr)
        if base in by_base:
            return by_base[base]

    return account.default_identity


def _attach_files(
    msg: EmailMessage,
    attachment_paths: list[str] | None,
    *,
    max_total_bytes: int = MAX_TOTAL_ATTACHMENT_BYTES,
    allowed_attachment_dirs: tuple[Path, ...] | None = None,
) -> list[AttachmentMeta]:
    """Validate and attach local files onto an EmailMessage."""
    if not attachment_paths:
        return []

    allowed_dirs = resolve_allowed_attachment_dirs(allowed_attachment_dirs)
    resolved: list[tuple[Path, int]] = []
    total_size = 0

    for raw_path in attachment_paths:
        if not isinstance(raw_path, str) or not raw_path.strip():
            raise ImapClientError("Attachment path must be a non-empty string")
        raw = Path(raw_path.strip()).expanduser()
        # Enforce allowlist before strict resolution/stat to avoid probing file existence outside it.
        _assert_path_in_allowed_dirs(
            raw.resolve(strict=False), allowed_dirs, action="attachment read"
        )
        try:
            path = raw.resolve(strict=True)
            st = path.stat()
        except OSError as exc:
            raise ImapClientError(f"Attachment not accessible: {raw} ({exc})") from exc

        _assert_path_in_allowed_dirs(path, allowed_dirs, action="attachment read")

        if not stat.S_ISREG(st.st_mode):
            raise ImapClientError(f"Attachment must be a regular file: {path}")

        total_size += st.st_size
        if total_size > max_total_bytes:
            limit_mb = max_total_bytes / (1024 * 1024)
            raise ImapClientError(
                f"Total attachment size exceeds {limit_mb:.0f} MiB limit "
                f"(reached {total_size} bytes at '{path.name}')"
            )
        resolved.append((path, st.st_size))

    attached: list[AttachmentMeta] = []
    for path, _expected_size in resolved:
        data = path.read_bytes()
        ctype, encoding = mimetypes.guess_type(path.name)
        if ctype is None or encoding is not None:
            ctype = "application/octet-stream"
        maintype, subtype = ctype.split("/", 1)
        if maintype == "multipart":
            maintype, subtype = "application", "octet-stream"
            ctype = "application/octet-stream"

        msg.add_attachment(
            data,
            maintype=maintype,
            subtype=subtype,
            filename=path.name,
        )
        attached.append(
            AttachmentMeta(
                filename=path.name,
                content_type=ctype,
                size=len(data),
            )
        )

    return attached


def build_draft_message(
    *,
    account: AccountConfig,
    to: list[str],
    subject: str,
    body: str,
    from_address: str | None = None,
    cc: list[str] | None = None,
    attachments: list[str] | None = None,
    allowed_attachment_dirs: tuple[Path, ...] | None = None,
    in_reply_to: str | None = None,
    references: str | None = None,
) -> EmailMessage:
    """Build an RFC 5322 plain-text UTF-8 EmailMessage for IMAP Draft APPEND."""
    identity = account.resolve_identity(from_address)

    cleaned_to = [
        _sanitize_header_value(addr, "To") for addr in to if addr and addr.strip()
    ]
    if not cleaned_to:
        raise ImapClientError("At least one recipient in 'to' is required")

    cleaned_cc = [
        _sanitize_header_value(addr, "Cc")
        for addr in (cc or [])
        if addr and addr.strip()
    ]
    cleaned_subject = _sanitize_header_value(subject, "Subject")

    domain = (
        identity.address.split("@", 1)[1]
        if "@" in identity.address
        else "localhost"
    )

    msg = EmailMessage()
    msg["From"] = identity.format_from()
    msg["To"] = ", ".join(cleaned_to)
    if cleaned_cc:
        msg["Cc"] = ", ".join(cleaned_cc)
    msg["Subject"] = cleaned_subject
    msg["Date"] = format_datetime(dt.datetime.now(dt.timezone.utc))
    msg["Message-ID"] = make_msgid(domain=domain)

    if in_reply_to:
        msg["In-Reply-To"] = _sanitize_header_value(in_reply_to, "In-Reply-To")
    if references:
        msg["References"] = _sanitize_header_value(references, "References")

    msg.set_content(body, subtype="plain", charset="utf-8")
    _attach_files(msg, attachments, allowed_attachment_dirs=allowed_attachment_dirs)
    return msg


def build_reply_draft_message(
    *,
    account: AccountConfig,
    original: MessageDetail,
    body: str,
    from_address: str | None = None,
    reply_all: bool = False,
    include_quote: bool = True,
    extra_cc: list[str] | None = None,
    attachments: list[str] | None = None,
    allowed_attachment_dirs: tuple[Path, ...] | None = None,
) -> EmailMessage:
    """Construct a threaded reply draft from an original MessageDetail."""
    identity = select_reply_identity(account, original, explicit_from=from_address)
    own_addresses = account.own_addresses_lower()

    reply_target_header = original.reply_to or original.sender
    primary_recipients = getaddresses([reply_target_header])
    to_list = _dedupe_addresses(primary_recipients, exclude=own_addresses)
    if not to_list:
        # Replying to a message sent by ourselves: fall back to original To.
        to_list = _dedupe_addresses(getaddresses([original.to]), exclude=own_addresses)
    if not to_list:
        # Self-addressed email fallback.
        to_list = _dedupe_addresses(primary_recipients)

    to_emails_lower = {addr.lower() for _, addr in getaddresses(to_list) if addr}

    cc_candidates: list[tuple[str, str]] = []
    if reply_all:
        cc_candidates.extend(getaddresses([original.to, original.cc]))
    if extra_cc:
        cc_candidates.extend(getaddresses(extra_cc))

    cc_list = _dedupe_addresses(
        cc_candidates,
        exclude=own_addresses | to_emails_lower,
    )

    subject = original.subject.strip()
    if not subject:
        reply_subject = "Re: (no subject)"
    elif _RE_PREFIX_RE.match(subject):
        reply_subject = subject
    else:
        reply_subject = f"Re: {subject}"

    orig_msg_id = original.message_id.strip() or None
    ref_tokens = [tok for tok in original.references.split() if tok]
    if orig_msg_id and orig_msg_id not in ref_tokens:
        ref_tokens.append(orig_msg_id)
    references_header = " ".join(ref_tokens) if ref_tokens else None

    full_body = body.rstrip()
    if include_quote and original.body_text:
        quoted_lines = "\n".join(
            f"> {line}" if line else ">" for line in original.body_text.splitlines()
        )
        attribution_parts = []
        if original.date:
            attribution_parts.append(f"On {original.date}")
        if original.sender:
            attribution_parts.append(f"{original.sender} wrote:")
        attribution = ", ".join(attribution_parts) if attribution_parts else "Original message:"
        full_body = f"{full_body}\n\n{attribution}\n{quoted_lines}"

    return build_draft_message(
        account=account,
        to=to_list,
        cc=cc_list,
        subject=reply_subject,
        body=full_body,
        from_address=identity.address,
        attachments=attachments,
        allowed_attachment_dirs=allowed_attachment_dirs,
        in_reply_to=orig_msg_id,
        references=references_header,
    )


class ImapDraftClient:
    """Short-lived IMAP client supporting only read operations and draft creation."""

    def __init__(
        self,
        account: AccountConfig,
        *,
        allowed_attachment_dirs: tuple[Path, ...] | None = None,
    ) -> None:
        self.account = account
        self.allowed_attachment_dirs = allowed_attachment_dirs

    @contextmanager
    def _connect(self) -> Iterator[imaplib.IMAP4]:
        password = self.account.resolve_password()
        conn: imaplib.IMAP4 | None = None
        try:
            if self.account.security == "ssl":
                ctx = _build_ssl_context(self.account)
                conn = imaplib.IMAP4_SSL(
                    self.account.host,
                    self.account.port,
                    ssl_context=ctx,
                    timeout=self.account.timeout,
                )
            else:
                conn = imaplib.IMAP4(
                    self.account.host,
                    self.account.port,
                    timeout=self.account.timeout,
                )
                if self.account.security == "starttls":
                    ctx = _build_ssl_context(self.account)
                    conn.starttls(ssl_context=ctx)

            typ, resp = conn.login(self.account.username, password)
            if typ != "OK":
                raise ImapClientError(
                    f"IMAP login failed for '{self.account.name}': {resp}"
                )
            yield conn
        except ImapClientError:
            raise
        except (imaplib.IMAP4.error, OSError, ssl.SSLError) as exc:
            raise ImapClientError(
                f"IMAP error for account '{self.account.name}' "
                f"({self.account.host}:{self.account.port}): {exc}"
            ) from exc
        finally:
            if conn is not None:
                try:
                    conn.logout()
                except Exception:
                    pass

    def _list_folders_on(self, conn: imaplib.IMAP4) -> list[FolderInfo]:
        typ, data = conn.list()
        if typ != "OK" or not data:
            raise ImapClientError(f"Failed to list IMAP folders: {data}")
        return _parse_list_response(data)

    def _resolve_folder_raw(self, conn: imaplib.IMAP4, folder: str) -> str:
        """Resolve a user-supplied folder name to its raw IMAP mailbox name."""
        if folder.upper() == "INBOX":
            return "INBOX"
        folders = self._list_folders_on(conn)
        for info in folders:
            if folder == info.name or folder == info.raw_name:
                return info.raw_name
        folder_lower = folder.lower()
        for info in folders:
            if folder_lower == info.name.lower() or folder_lower == info.raw_name.lower():
                return info.raw_name
        return encode_imap_utf7(folder)

    def _resolve_drafts_folder(self, conn: imaplib.IMAP4) -> FolderInfo:
        folders = self._list_folders_on(conn)

        if self.account.drafts_folder:
            target = self.account.drafts_folder
            for info in folders:
                if target in (info.name, info.raw_name) or target.lower() in (
                    info.name.lower(),
                    info.raw_name.lower(),
                ):
                    return info
            return FolderInfo(
                name=target,
                raw_name=encode_imap_utf7(target),
                flags=[],
                delimiter=None,
            )

        # Prefer RFC 6154 SPECIAL-USE \Drafts attribute.
        for info in folders:
            if any(flag.lower() == "\\drafts" for flag in info.flags):
                return info

        # Fallback to common names.
        for candidate in ("drafts", "brouillons", "inbox.drafts"):
            for info in folders:
                if info.name.lower() == candidate:
                    return info

        raise ImapClientError(
            f"Could not detect Drafts folder for account '{self.account.name}'. "
            "Set 'drafts_folder' explicitly in config.toml."
        )

    def _select_readonly(self, conn: imaplib.IMAP4, folder: str) -> str:
        raw_folder = self._resolve_folder_raw(conn, folder)
        typ, resp = conn.select(quote_imap_string(raw_folder), readonly=True)
        if typ != "OK":
            raise ImapClientError(
                f"Failed to open folder '{folder}' (readonly): {resp}"
            )
        return raw_folder

    def check_connection(self) -> dict[str, object]:
        """Verify login and Drafts folder discovery for diagnostics."""
        with self._connect() as conn:
            folders = self._list_folders_on(conn)
            drafts = self._resolve_drafts_folder(conn)
            return {
                "account": self.account.name,
                "host": self.account.host,
                "port": self.account.port,
                "security": self.account.security,
                "identities": [id_.address for id_ in self.account.all_identities()],
                "folders_count": len(folders),
                "drafts_folder": drafts.name,
            }

    def list_folders(self) -> list[FolderInfo]:
        with self._connect() as conn:
            return self._list_folders_on(conn)

    def _uid_search(
        self,
        conn: imaplib.IMAP4,
        *,
        query: str | None,
        from_addr: str | None,
        to_addr: str | None,
        subject: str | None,
        unread_only: bool,
        since: str | None,
        before: str | None,
    ) -> tuple[list[str], dict[str, str]]:
        """Execute UID SEARCH, falling back to client-side filtering for non-ASCII."""
        ascii_terms: list[str] = []
        client_filters: dict[str, str] = {}

        if unread_only:
            ascii_terms.append("UNSEEN")
        if since:
            ascii_terms.extend(["SINCE", format_imap_date(since)])
        if before:
            ascii_terms.extend(["BEFORE", format_imap_date(before)])

        def add_text_criterion(imap_key: str, filter_key: str, value: str | None) -> None:
            if not value:
                return
            cleaned = value.strip()
            if not cleaned:
                return
            if cleaned.isascii():
                ascii_terms.extend([imap_key, quote_imap_string(cleaned)])
            else:
                client_filters[filter_key] = cleaned.lower()

        add_text_criterion("FROM", "from", from_addr)
        add_text_criterion("TO", "to", to_addr)
        add_text_criterion("SUBJECT", "subject", subject)
        add_text_criterion("TEXT", "query", query)

        if not ascii_terms:
            ascii_terms = ["ALL"]

        typ, data = conn.uid("SEARCH", *ascii_terms)
        if typ != "OK" or not data:
            raise ImapClientError(f"IMAP UID SEARCH failed: {data}")

        raw_uids = data[0] if isinstance(data[0], bytes) else b""
        uids = [uid.decode("ascii") for uid in raw_uids.split() if uid.isdigit()]
        return uids, client_filters

    def _fetch_summaries_on(
        self,
        conn: imaplib.IMAP4,
        folder_display: str,
        uids: list[str],
    ) -> list[MessageSummary]:
        if not uids:
            return []

        uid_set = ",".join(uids)
        typ, data = conn.uid(
            "FETCH",
            uid_set,
            "(FLAGS RFC822.SIZE BODY.PEEK[HEADER.FIELDS (FROM TO CC SUBJECT DATE MESSAGE-ID)])",
        )
        if typ != "OK" or not data:
            raise ImapClientError(f"IMAP UID FETCH headers failed: {data}")

        summaries: list[MessageSummary] = []
        for meta, header_bytes in _iter_fetch_entries(data):
            uid_match = _UID_RE.search(meta)
            if not uid_match:
                continue
            uid = uid_match.group(1).decode("ascii")
            flags = _parse_flags(meta)
            size_match = _SIZE_RE.search(meta)
            size = int(size_match.group(1)) if size_match else None

            parsed = email.message_from_bytes(header_bytes, policy=email.policy.default)
            summaries.append(
                MessageSummary(
                    uid=uid,
                    folder=folder_display,
                    account=self.account.name,
                    subject=_header_str(parsed, "Subject"),
                    sender=_header_str(parsed, "From"),
                    to=_header_str(parsed, "To"),
                    cc=_header_str(parsed, "Cc"),
                    date=_header_str(parsed, "Date"),
                    message_id=_header_str(parsed, "Message-ID"),
                    unread="\\Seen" not in flags,
                    flags=flags,
                    size=size,
                )
            )

        summaries.sort(key=lambda item: int(item.uid), reverse=True)
        return summaries

    def search_messages(
        self,
        *,
        folder: str = "INBOX",
        query: str | None = None,
        from_addr: str | None = None,
        to_addr: str | None = None,
        subject: str | None = None,
        unread_only: bool = False,
        since: str | None = None,
        before: str | None = None,
        limit: int = 20,
    ) -> list[MessageSummary]:
        capped_limit = max(1, min(limit, 100))
        with self._connect() as conn:
            self._select_readonly(conn, folder)
            uids, client_filters = self._uid_search(
                conn,
                query=query,
                from_addr=from_addr,
                to_addr=to_addr,
                subject=subject,
                unread_only=unread_only,
                since=since,
                before=before,
            )
            if not uids:
                return []

            # Newest UIDs first.
            uids_sorted = sorted(uids, key=int, reverse=True)
            if not client_filters:
                return self._fetch_summaries_on(conn, folder, uids_sorted[:capped_limit])

            # Client-side UTF-8 header filter across recent window.
            window = uids_sorted[: max(200, capped_limit * 5)]
            summaries = self._fetch_summaries_on(conn, folder, window)
            filtered: list[MessageSummary] = []
            for item in summaries:
                if "from" in client_filters and client_filters["from"] not in item.sender.lower():
                    continue
                if "to" in client_filters and client_filters["to"] not in item.to.lower():
                    continue
                if "subject" in client_filters and client_filters["subject"] not in item.subject.lower():
                    continue
                if "query" in client_filters:
                    needle = client_filters["query"]
                    haystack = f"{item.subject}\n{item.sender}\n{item.to}".lower()
                    if needle not in haystack:
                        continue
                filtered.append(item)
                if len(filtered) >= capped_limit:
                    break
            return filtered

    def list_drafts(self, *, limit: int = 20) -> tuple[str, list[MessageSummary]]:
        capped_limit = max(1, min(limit, 100))
        with self._connect() as conn:
            drafts = self._resolve_drafts_folder(conn)
            typ, resp = conn.select(quote_imap_string(drafts.raw_name), readonly=True)
            if typ != "OK":
                raise ImapClientError(
                    f"Failed to open Drafts folder '{drafts.name}': {resp}"
                )
            typ, data = conn.uid("SEARCH", "ALL")
            if typ != "OK" or not data:
                raise ImapClientError(f"Failed to search Drafts: {data}")
            raw_uids = data[0] if isinstance(data[0], bytes) else b""
            uids = sorted(
                (uid.decode("ascii") for uid in raw_uids.split() if uid.isdigit()),
                key=int,
                reverse=True,
            )
            return drafts.name, self._fetch_summaries_on(
                conn, drafts.name, uids[:capped_limit]
            )

    def _read_message_on(
        self,
        conn: imaplib.IMAP4,
        *,
        folder: str,
        uid: str,
        max_chars: int,
    ) -> MessageDetail:
        cleaned_uid = str(uid).strip()
        if not cleaned_uid.isdigit():
            raise ImapClientError(f"Invalid message UID '{uid}': must be digits")

        self._select_readonly(conn, folder)
        typ, data = conn.uid("FETCH", cleaned_uid, "(FLAGS BODY.PEEK[])")
        if typ != "OK" or not data:
            raise ImapClientError(
                f"Failed to fetch message UID {cleaned_uid} in '{folder}': {data}"
            )

        entries = list(_iter_fetch_entries(data))
        if not entries:
            raise ImapClientError(
                f"Message UID {cleaned_uid} not found in folder '{folder}'"
            )

        meta, raw_bytes = entries[0]
        flags = _parse_flags(meta)
        parsed = email.message_from_bytes(raw_bytes, policy=email.policy.default)

        body_text, body_source, attachments = extract_body_and_attachments(parsed)
        truncated = False
        if len(body_text) > max_chars:
            body_text = body_text[:max_chars]
            truncated = True

        return MessageDetail(
            uid=cleaned_uid,
            folder=folder,
            account=self.account.name,
            subject=_header_str(parsed, "Subject"),
            sender=_header_str(parsed, "From"),
            to=_header_str(parsed, "To"),
            cc=_header_str(parsed, "Cc"),
            reply_to=_header_str(parsed, "Reply-To"),
            date=_header_str(parsed, "Date"),
            message_id=_header_str(parsed, "Message-ID"),
            in_reply_to=_header_str(parsed, "In-Reply-To"),
            references=_header_str(parsed, "References"),
            unread="\\Seen" not in flags,
            flags=flags,
            body_text=body_text,
            body_source=body_source,
            truncated=truncated,
            attachments=attachments,
            delivered_to=_headers_joined(parsed, ("Delivered-To", "X-Original-To")),
        )

    def read_message(
        self,
        *,
        uid: str,
        folder: str = "INBOX",
        max_chars: int = 20000,
    ) -> MessageDetail:
        capped_chars = max(500, min(max_chars, 100000))
        with self._connect() as conn:
            return self._read_message_on(
                conn, folder=folder, uid=uid, max_chars=capped_chars
            )

    def download_attachment(
        self,
        *,
        uid: str,
        folder: str = "INBOX",
        filename: str | None = None,
        attachment_index: int | None = None,
        output_dir: str | None = None,
        overwrite: bool = False,
        max_bytes: int = MAX_DOWNLOAD_ATTACHMENT_BYTES,
    ) -> DownloadedAttachment:
        """Fetch an email attachment (readonly, BODY.PEEK[]) and save it safely to disk."""
        cleaned_uid = str(uid).strip()
        if not cleaned_uid.isdigit():
            raise ImapClientError(f"Invalid message UID '{uid}': must be digits")

        with self._connect() as conn:
            self._select_readonly(conn, folder)
            typ, data = conn.uid("FETCH", cleaned_uid, "(FLAGS BODY.PEEK[])")
            if typ != "OK" or not data:
                raise ImapClientError(
                    f"Failed to fetch message UID {cleaned_uid} in '{folder}': {data}"
                )
            entries = list(_iter_fetch_entries(data))
            if not entries:
                raise ImapClientError(
                    f"Message UID {cleaned_uid} not found in folder '{folder}'"
                )
            _, raw_bytes = entries[0]

        parsed = email.message_from_bytes(raw_bytes, policy=email.policy.default)
        _, _, attachments = extract_body_and_attachments_with_data(parsed)
        if not attachments:
            raise ImapClientError(
                f"Message UID {cleaned_uid} in '{folder}' has no attachments"
            )

        selected_idx: int | None = None
        if attachment_index is not None:
            if not (0 <= attachment_index < len(attachments)):
                raise ImapClientError(
                    f"attachment_index {attachment_index} out of range "
                    f"(message has {len(attachments)} attachment(s))"
                )
            selected_idx = attachment_index
        elif filename is not None and filename.strip():
            needle = filename.strip()
            for idx, (meta, _) in enumerate(attachments):
                if meta.filename == needle:
                    selected_idx = idx
                    break
            if selected_idx is None:
                needle_lower = needle.lower()
                for idx, (meta, _) in enumerate(attachments):
                    if meta.filename.lower() == needle_lower:
                        selected_idx = idx
                        break
            if selected_idx is None:
                available = ", ".join(
                    f"[{i}] {meta.filename}" for i, (meta, _) in enumerate(attachments)
                )
                raise ImapClientError(
                    f"Attachment '{filename}' not found in UID {cleaned_uid}. "
                    f"Available: {available}"
                )
        elif len(attachments) == 1:
            selected_idx = 0
        else:
            available = ", ".join(
                f"[{i}] {meta.filename}" for i, (meta, _) in enumerate(attachments)
            )
            raise ImapClientError(
                f"Message UID {cleaned_uid} has multiple attachments; specify "
                f"'filename' or 'attachment_index'. Available: {available}"
            )

        meta, payload = attachments[selected_idx]
        if len(payload) > max_bytes:
            limit_mb = max_bytes / (1024 * 1024)
            raise ImapClientError(
                f"Attachment '{meta.filename}' ({len(payload)} bytes) exceeds "
                f"{limit_mb:.0f} MiB download limit"
            )

        target_dir = (
            Path(output_dir).expanduser()
            if output_dir and output_dir.strip()
            else resolve_default_download_dir()
        )
        allowed_dirs = resolve_allowed_attachment_dirs(self.allowed_attachment_dirs)
        resolved_target = target_dir.resolve()
        _assert_path_in_allowed_dirs(
            resolved_target, allowed_dirs, action="attachment download"
        )
        resolved_target.mkdir(parents=True, exist_ok=True)

        safe_name = sanitize_attachment_filename(meta.filename, fallback_index=selected_idx)
        dest = _unique_destination(resolved_target, safe_name, overwrite=overwrite)
        dest.write_bytes(payload)
        os.chmod(dest, stat.S_IRUSR | stat.S_IWUSR)

        digest = hashlib.sha256(payload).hexdigest()
        return DownloadedAttachment(
            account=self.account.name,
            folder=folder,
            uid=cleaned_uid,
            filename=meta.filename,
            saved_path=str(dest),
            content_type=meta.content_type,
            size=len(payload),
            sha256=digest,
        )

    def _append_draft_on(
        self,
        conn: imaplib.IMAP4,
        msg: EmailMessage,
    ) -> DraftResult:
        drafts = self._resolve_drafts_folder(conn)
        raw_message = msg.as_bytes(policy=email.policy.SMTP)
        timestamp = imaplib.Time2Internaldate(time.time())
        typ, resp = conn.append(
            quote_imap_string(drafts.raw_name),
            "(\\Draft \\Seen)",
            timestamp,
            raw_message,
        )
        if typ != "OK":
            raise ImapClientError(
                f"Failed to append draft to '{drafts.name}': {resp}"
            )

        draft_uid: str | None = None
        for item in resp or []:
            if isinstance(item, bytes):
                match = _APPENDUID_RE.search(item)
                if match:
                    draft_uid = match.group(1).decode("ascii")
                    break

        to_list = _dedupe_addresses(getaddresses(msg.get_all("To", [])))
        cc_list = _dedupe_addresses(getaddresses(msg.get_all("Cc", [])))
        _, _, attached = extract_body_and_attachments(msg)
        return DraftResult(
            account=self.account.name,
            drafts_folder=drafts.name,
            draft_uid=draft_uid,
            message_id=str(msg["Message-ID"]),
            from_header=str(msg["From"]),
            to=to_list,
            cc=cc_list,
            subject=str(msg["Subject"]),
            in_reply_to=str(msg["In-Reply-To"]) if msg.get("In-Reply-To") else None,
            attachments=attached,
        )

    def create_draft(
        self,
        *,
        to: list[str],
        subject: str,
        body: str,
        from_address: str | None = None,
        cc: list[str] | None = None,
        attachments: list[str] | None = None,
    ) -> DraftResult:
        msg = build_draft_message(
            account=self.account,
            to=to,
            subject=subject,
            body=body,
            from_address=from_address,
            cc=cc,
            attachments=attachments,
            allowed_attachment_dirs=self.allowed_attachment_dirs,
        )
        with self._connect() as conn:
            return self._append_draft_on(conn, msg)

    def create_reply_draft(
        self,
        *,
        uid: str,
        body: str,
        folder: str = "INBOX",
        from_address: str | None = None,
        reply_all: bool = False,
        include_quote: bool = True,
        cc: list[str] | None = None,
        attachments: list[str] | None = None,
    ) -> DraftResult:
        with self._connect() as conn:
            original = self._read_message_on(
                conn, folder=folder, uid=uid, max_chars=50000
            )
            msg = build_reply_draft_message(
                account=self.account,
                original=original,
                body=body,
                from_address=from_address,
                reply_all=reply_all,
                include_quote=include_quote,
                extra_cc=cc,
                attachments=attachments,
                allowed_attachment_dirs=self.allowed_attachment_dirs,
            )
            return self._append_draft_on(conn, msg)
