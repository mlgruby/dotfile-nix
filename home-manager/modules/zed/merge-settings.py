"""Merge managed Zed defaults into a writable, private JSONC settings file."""

import json
import os
import re
import stat
import sys
import tempfile
from pathlib import Path

# Match strings first so comment markers and commas inside strings survive.
JSONC_TOKENS = re.compile(r'"(?:[^"\\]|\\.)*"|//[^\r\n]*|/\*[\s\S]*?\*/')
TRAILING_COMMAS = re.compile(r'"(?:[^"\\]|\\.)*"|,(?=\s*[}\]])')


def parse_settings(text):
    without_comments = JSONC_TOKENS.sub(
        lambda match: match[0] if match[0].startswith('"') else " ", text
    )
    normalized = TRAILING_COMMAS.sub(
        lambda match: match[0] if match[0].startswith('"') else "", without_comments
    )
    result = json.loads(normalized)
    if not isinstance(result, dict):
        raise ValueError("Expected a JSON object")
    return result


def merge_defaults(defaults, existing):
    merged = dict(existing)
    for key, value in defaults.items():
        if key not in merged:
            merged[key] = value
        elif isinstance(value, dict) and isinstance(merged[key], dict):
            merged[key] = merge_defaults(value, merged[key])
    return merged


def write_private(path, content):
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(content)
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def apply(defaults_path, settings_path):
    defaults = parse_settings(defaults_path.read_text(encoding="utf-8"))
    settings_path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    if settings_path.is_symlink() and not settings_path.exists():
        raise ValueError("Settings symlink has no target")

    original = settings_path.read_text(encoding="utf-8") if settings_path.exists() else ""
    existing = parse_settings(original) if settings_path.exists() else {}
    merged = merge_defaults(defaults, existing)

    if original and existing == merged and not settings_path.is_symlink():
        if stat.S_IMODE(settings_path.stat().st_mode) != 0o600:
            settings_path.chmod(0o600)
        return

    if original and existing != merged:
        # Keep the original JSONC (including comments) privately on this Mac.
        backup = settings_path.with_name("settings.json.before-nix")
        if not backup.exists() and not backup.is_symlink():
            with os.fdopen(
                os.open(backup, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600),
                "w", encoding="utf-8"
            ) as handle:
                handle.write(original)

    content = original if original and merged == existing else json.dumps(merged, indent=2) + "\n"
    write_private(settings_path, content)


if __name__ == "__main__":
    try:
        apply(Path(sys.argv[1]), Path(sys.argv[2]))
    except (OSError, UnicodeError, ValueError):
        # JSON parsing errors can contain private values; keep logs generic.
        sys.exit("Zed settings migration failed; check the local settings file.")
