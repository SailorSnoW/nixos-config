"""Unit tests for imap-draft-mcp (config, aliases, MIME, HTML, UTF-7, drafts, mock IMAP)."""

from __future__ import annotations

import asyncio
import email
import email.policy
import os
import stat
from email.message import EmailMessage
from pathlib import Path
from unittest.mock import MagicMock, patch

import pytest

from imap_draft_mcp.config import (
    AccountConfig,
    ConfigError,
    EXAMPLE_CONFIG,
    Identity,
    is_loopback_host,
    load_config,
)
from imap_draft_mcp.imap_client import (
    ImapClientError,
    ImapDraftClient,
    MessageDetail,
    _parse_list_response,
    build_draft_message,
    build_reply_draft_message,
    decode_imap_utf7,
    encode_imap_utf7,
    extract_body_and_attachments,
    format_imap_date,
    html_to_text,
    select_reply_identity,
)
from imap_draft_mcp.server import build_mcp_server


def _sample_account(
    *,
    name: str = "proton",
    host: str = "127.0.0.1",
    port: int = 1143,
    security: str = "starttls",
    tls_verify: bool = False,
    from_address: str = "snow@pm.me",
    from_name: str | None = "SnoW",
    aliases: tuple[Identity, ...] = (),
) -> AccountConfig:
    return AccountConfig(
        name=name,
        host=host,
        port=port,
        security=security,  # type: ignore[arg-type]
        tls_verify=tls_verify,
        ca_file=None,
        username=from_address,
        from_address=from_address,
        from_name=from_name,
        drafts_folder=None,
        timeout=15.0,
        aliases=aliases,
        password_env="TEST_IMAP_PW",
    )


def test_loopback_detection() -> None:
    assert is_loopback_host("127.0.0.1")
    assert is_loopback_host("::1")
    assert is_loopback_host("localhost")
    assert not is_loopback_host("imap.example.com")
    assert not is_loopback_host("192.168.1.10")


def test_example_config_is_proton_only_and_valid_toml(tmp_path: Path) -> None:
    assert "migadu" not in EXAMPLE_CONFIG.lower()
    cfg_path = tmp_path / "example.toml"
    cfg_path.write_text(EXAMPLE_CONFIG, encoding="utf-8")
    loaded = load_config(cfg_path)
    assert list(loaded.accounts) == ["proton"]
    proton = loaded.get_account("proton")
    assert len(proton.aliases) == 3
    assert proton.resolve_identity("pro").address == "pro@yourdomain.tld"
    assert proton.resolve_identity("contact").name is None


def test_config_rejects_plaintext_password(tmp_path: Path) -> None:
    cfg = tmp_path / "config.toml"
    cfg.write_text(
        """
[accounts.proton]
host = "127.0.0.1"
port = 1143
security = "starttls"
tls_verify = false
username = "me@pm.me"
password = "secret"
""",
        encoding="utf-8",
    )
    with pytest.raises(ConfigError, match="plaintext 'password'"):
        load_config(cfg)


def test_config_rejects_tls_verify_false_on_remote_host(tmp_path: Path) -> None:
    cfg = tmp_path / "config.toml"
    cfg.write_text(
        """
[accounts.remote]
host = "imap.example.com"
port = 993
security = "ssl"
tls_verify = false
username = "me@example.com"
password_env = "REMOTE_PW"
""",
        encoding="utf-8",
    )
    with pytest.raises(ConfigError, match="only allowed on loopback"):
        load_config(cfg)


def test_config_proton_aliases_and_password_file_permissions(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    pw_file = tmp_path / "proton.pw"
    pw_file.write_text("bridge-secret\n", encoding="utf-8")
    os.chmod(pw_file, stat.S_IRUSR | stat.S_IWUSR)

    cfg = tmp_path / "config.toml"
    cfg.write_text(
        f"""
default_account = "proton"

[accounts.proton]
host = "127.0.0.1"
port = 1143
security = "starttls"
tls_verify = false
username = "main@pm.me"
from_address = "main@pm.me"
from_name = "SnoW"
password_file = "{pw_file}"
aliases = [
  "alt@pm.me",
  {{ address = "pro@domain.tld", name = "Lois Pro", label = "pro" }},
  {{ address = "bare@domain.tld", name = "", label = "bare" }},
]
""",
        encoding="utf-8",
    )

    loaded = load_config(cfg)
    proton = loaded.get_account()
    assert proton.resolve_password() == "bridge-secret"
    assert proton.resolve_identity(None).format_from() == "SnoW <main@pm.me>"
    assert proton.resolve_identity("alt@pm.me").format_from() == "SnoW <alt@pm.me>"
    assert proton.resolve_identity("pro").format_from() == "Lois Pro <pro@domain.tld>"
    assert proton.resolve_identity("bare").format_from() == "bare@domain.tld"

    with pytest.raises(ConfigError, match="unknown sender address/alias"):
        proton.resolve_identity("not-configured@pm.me")

    os.chmod(pw_file, 0o644)
    with pytest.raises(ConfigError, match="insecure permissions"):
        proton.resolve_password()


def test_config_rejects_duplicate_aliases_and_labels(tmp_path: Path) -> None:
    dup_addr = tmp_path / "dup_addr.toml"
    dup_addr.write_text(
        """
[accounts.proton]
host = "127.0.0.1"
port = 1143
security = "starttls"
tls_verify = false
username = "main@pm.me"
password_env = "PW"
aliases = ["MAIN@pm.me"]
""",
        encoding="utf-8",
    )
    with pytest.raises(ConfigError, match="duplicate address"):
        load_config(dup_addr)

    dup_label = tmp_path / "dup_label.toml"
    dup_label.write_text(
        """
[accounts.proton]
host = "127.0.0.1"
port = 1143
security = "starttls"
tls_verify = false
username = "main@pm.me"
password_env = "PW"
aliases = [
  { address = "a@pm.me", label = "pro" },
  { address = "b@pm.me", label = "PRO" },
]
""",
        encoding="utf-8",
    )
    with pytest.raises(ConfigError, match="duplicate alias label"):
        load_config(dup_label)


def test_imap_utf7_roundtrip() -> None:
    for name in ("INBOX", "Drafts", "Envoyés", "Éléments supprimés", "R&D / Projets"):
        encoded = encode_imap_utf7(name)
        assert encoded.isascii()
        assert decode_imap_utf7(encoded) == name


def test_format_imap_date_locale_independent() -> None:
    assert format_imap_date("2026-12-05") == "05-Dec-2026"
    assert format_imap_date("2026-02-14") == "14-Feb-2026"
    with pytest.raises(ImapClientError):
        format_imap_date("12/05/2026")


def test_html_to_text_and_multipart_extraction() -> None:
    msg = EmailMessage()
    msg["From"] = "Alice <alice@example.com>"
    msg["To"] = "snow@pm.me"
    msg["Subject"] = "Facture décembre"
    msg.set_content(
        "<html><head><style>p{color:red}</style></head>"
        "<body><p>Bonjour,</p><p>Voir <a href='https://example.com/doc'>le lien</a>.</p>"
        "<script>alert(1)</script></body></html>",
        subtype="html",
    )
    msg.add_attachment(
        b"%PDF-1.4 fake",
        maintype="application",
        subtype="pdf",
        filename="facture.pdf",
    )

    body, source, attachments = extract_body_and_attachments(msg)
    assert source == "text/html"
    assert "Bonjour," in body
    assert "le lien (https://example.com/doc)" in body
    assert "alert(1)" not in body
    assert "color:red" not in body
    assert len(attachments) == 1
    assert attachments[0].filename == "facture.pdf"
    assert attachments[0].content_type == "application/pdf"
    assert html_to_text("<p>A</p><br><p>B</p>") == "A\n\nB"


def test_parse_list_response_with_special_use_and_utf7() -> None:
    raw = [
        b'(\\HasNoChildren) "/" "INBOX"',
        b'(\\HasNoChildren \\Drafts) "/" "Drafts"',
        b'(\\HasNoChildren \\Sent) "/" "Envoy&AOk-s"',
    ]
    folders = _parse_list_response(raw)
    assert [f.name for f in folders] == ["INBOX", "Drafts", "Envoyés"]
    assert "\\Drafts" in folders[1].flags


def test_reply_auto_detects_receiving_proton_alias_and_excludes_all_own_aliases() -> None:
    acc = _sample_account(
        from_address="snow@pm.me",
        from_name="SnoW",
        aliases=(
            Identity(address="pro@domain.tld", name="Pro Name", label="pro"),
            Identity(address="alt@pm.me", name="SnoW", label="alt"),
        ),
    )

    original = MessageDetail(
        uid="42",
        folder="INBOX",
        account="proton",
        subject="Point projet",
        sender="Alice <alice@example.com>",
        to="Pro Name <pro@domain.tld>, Bob <bob@example.com>",
        cc="Carol <carol@example.com>, snow@pm.me, alt+tag@pm.me",
        reply_to="",
        date="Sat, 12 Dec 2026 10:00:00 +0100",
        message_id="<orig-1@example.com>",
        in_reply_to="",
        references="<root-0@example.com>",
        unread=True,
        flags=[],
        body_text="Peux-tu valider ?",
        body_source="text/plain",
        truncated=False,
        attachments=[],
    )

    reply = build_reply_draft_message(
        account=acc,
        original=original,
        body="Oui, c'est bon pour moi.",
        reply_all=True,
        include_quote=True,
    )

    # Automatically replies from the alias that received the email (pro@domain.tld).
    assert reply["From"] == "Pro Name <pro@domain.tld>"
    assert "@domain.tld>" in reply["Message-ID"]
    assert reply["To"] == "Alice <alice@example.com>"
    assert "Bob <bob@example.com>" in reply["Cc"]
    assert "Carol <carol@example.com>" in reply["Cc"]
    # None of our own aliases (including +tag variants) should appear in Cc.
    assert "snow@pm.me" not in reply["Cc"]
    assert "pro@domain.tld" not in reply["Cc"]
    assert "alt+tag@pm.me" not in reply["Cc"]
    assert reply["Subject"] == "Re: Point projet"
    assert reply["In-Reply-To"] == "<orig-1@example.com>"
    assert reply["References"] == "<root-0@example.com> <orig-1@example.com>"
    content = reply.get_content()
    assert "Oui, c'est bon pour moi." in content
    assert "> Peux-tu valider ?" in content


def test_select_reply_identity_delivered_to_plus_tag_and_override() -> None:
    acc = _sample_account(
        from_address="snow@pm.me",
        from_name="SnoW",
        aliases=(
            Identity(address="shop@domain.tld", name=None, label="shop"),
            Identity(address="pro@domain.tld", name="Pro", label="pro"),
        ),
    )

    bcc_msg = MessageDetail(
        uid="7",
        folder="INBOX",
        account="proton",
        subject="Commande",
        sender="Store <store@example.com>",
        to="undisclosed-recipients:;",
        cc="",
        reply_to="",
        date="Sat, 12 Dec 2026 10:00:00 +0100",
        message_id="<m7@example.com>",
        in_reply_to="",
        references="",
        unread=True,
        flags=[],
        body_text="Votre colis est prêt.",
        body_source="text/plain",
        truncated=False,
        attachments=[],
        delivered_to="shop+orders@domain.tld",
    )

    assert select_reply_identity(acc, bcc_msg).address == "shop@domain.tld"
    assert select_reply_identity(acc, bcc_msg, explicit_from="pro").address == "pro@domain.tld"


def test_build_draft_with_alias_label_and_header_injection_rejection() -> None:
    acc = _sample_account(
        from_address="snow@pm.me",
        from_name="SnoW",
        aliases=(Identity(address="pro@domain.tld", name="Lois Pro", label="pro"),),
    )

    msg = build_draft_message(
        account=acc,
        to=["bob@example.com"],
        subject="Hello",
        body="Body",
        from_address="pro",
    )
    assert msg["From"] == "Lois Pro <pro@domain.tld>"

    with pytest.raises(ImapClientError, match="CR or LF"):
        build_draft_message(
            account=acc,
            to=["bob@example.com"],
            subject="Hello\r\nBcc: evil@example.com",
            body="test",
        )


def test_mock_imap_read_readonly_and_append_reply_draft_with_alias(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("TEST_IMAP_PW", "bridge-pass")
    acc = _sample_account(
        from_address="snow@pm.me",
        from_name="SnoW",
        aliases=(Identity(address="pro@domain.tld", name="Pro", label="pro"),),
    )

    raw_email = EmailMessage()
    raw_email["From"] = "Alice <alice@example.com>"
    raw_email["To"] = "pro@domain.tld"
    raw_email["Delivered-To"] = "pro@domain.tld"
    raw_email["Subject"] = "Bonjour"
    raw_email["Date"] = "Sat, 12 Dec 2026 11:00:00 +0100"
    raw_email["Message-ID"] = "<msg-99@example.com>"
    raw_email.set_content("Corps du message original.")
    raw_bytes = raw_email.as_bytes(policy=email.policy.SMTP)

    fake_conn = MagicMock()
    fake_conn.login.return_value = ("OK", [b"Logged in"])
    fake_conn.list.return_value = (
        "OK",
        [
            b'(\\HasNoChildren) "/" "INBOX"',
            b'(\\HasNoChildren \\Drafts) "/" "Drafts"',
        ],
    )
    fake_conn.select.return_value = ("OK", [b"1"])
    fake_conn.uid.return_value = (
        "OK",
        [
            (b"1 (UID 99 BODY[] {123}", raw_bytes),
            b" FLAGS ())",
        ],
    )
    fake_conn.append.return_value = ("OK", [b"[APPENDUID 1 555] APPEND completed"])

    with patch("imap_draft_mcp.imap_client.imaplib.IMAP4", return_value=fake_conn):
        client = ImapDraftClient(acc)
        result = client.create_reply_draft(
            uid="99",
            body="Merci Alice !",
            folder="INBOX",
        )

    fake_conn.starttls.assert_called_once()
    fake_conn.select.assert_called_with('"INBOX"', readonly=True)
    fake_conn.uid.assert_called_with("FETCH", "99", "(FLAGS BODY.PEEK[])")
    fake_conn.append.assert_called_once()
    append_args = fake_conn.append.call_args[0]
    assert append_args[0] == '"Drafts"'
    assert append_args[1] == "(\\Draft \\Seen)"
    assert result.from_header == "Pro <pro@domain.tld>"
    assert result.draft_uid == "555"
    assert result.drafts_folder == "Drafts"
    assert result.subject == "Re: Bonjour"
    assert result.in_reply_to == "<msg-99@example.com>"


def test_draft_utf8_smtp_serialization_roundtrip() -> None:
    acc = _sample_account(from_address="snow@pm.me", from_name="Léo SnoW")
    msg = build_draft_message(
        account=acc,
        to=['"Dupont, Claire" <claire@example.com>'],
        cc=["étienne@example.com"],
        subject="Réunion d'été — café",
        body="Bonjour Claire,\n\nÀ bientôt !\n",
    )
    raw = msg.as_bytes(policy=email.policy.SMTP)
    assert b"\r\n" in raw
    parsed = email.message_from_bytes(raw, policy=email.policy.default)
    assert parsed["Subject"] == "Réunion d'été — café"
    assert "Claire" in parsed["To"]
    assert "À bientôt !" in parsed.get_content()


def test_mcp_server_registers_only_safe_tools_and_exposes_aliases(
    tmp_path: Path,
) -> None:
    cfg = tmp_path / "config.toml"
    cfg.write_text(
        """
default_account = "proton"

[accounts.proton]
host = "127.0.0.1"
port = 1143
security = "starttls"
tls_verify = false
username = "snow@pm.me"
from_address = "snow@pm.me"
from_name = "SnoW"
password_env = "PROTON_PW"
aliases = [
  "alias@pm.me",
  { address = "pro@domain.tld", name = "Pro", label = "pro" },
]
""",
        encoding="utf-8",
    )
    server = build_mcp_server(cfg)
    tools = asyncio.run(server.list_tools())
    tool_names = {tool.name for tool in tools}
    assert tool_names == {
        "list_accounts",
        "list_folders",
        "search_messages",
        "read_message",
        "list_drafts",
        "create_draft",
        "create_reply_draft",
    }

    result = asyncio.run(server.call_tool("list_accounts", {}))
    assert not result.is_error
    assert result.structured_content is not None
    assert result.structured_content["default_account"] == "proton"
    proton_info = result.structured_content["accounts"][0]
    assert proton_info["from_address"] == "snow@pm.me"
    assert [a["address"] for a in proton_info["aliases"]] == [
        "alias@pm.me",
        "pro@domain.tld",
    ]
    assert proton_info["aliases"][1]["label"] == "pro"
