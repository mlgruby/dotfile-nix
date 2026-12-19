# home-manager/modules/codex.nix
#
# Codex CLI mutable configuration defaults.
#
# Keeps ~/.codex/config.toml writable (so Codex can manage trust_level,
# plugins, and runtime state) while ensuring [tui].copy_on_select = "always"
# so selections copy automatically in Herdr.app as well as Ghostty.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  ensureCodexCopyOnSelect = pkgs.writeScript "ensure-codex-copy-on-select.py" ''
    #!${pkgs.python3}/bin/python3
    import os
    import re
    import sys
    import tempfile
    import tomllib
    from pathlib import Path

    config_path = Path(sys.argv[1])
    config_path.parent.mkdir(parents=True, exist_ok=True)

    if config_path.is_symlink():
        content = config_path.read_text(encoding="utf-8")
        config_path.unlink()
        config_path.write_text(content, encoding="utf-8")

    if not config_path.exists():
        content = '[tui]\ncopy_on_select = "always"\n'
    else:
        raw = config_path.read_text(encoding="utf-8")
        parsed = tomllib.loads(raw)
        if parsed.get("tui", {}).get("copy_on_select") == "always":
            sys.exit(0)

        lines = raw.splitlines(keepends=True)
        tui_idx = next(
            (i for i, line in enumerate(lines) if re.match(r"^\s*\[tui\]\s*(#.*)?$", line)),
            None,
        )
        if tui_idx is None:
            sep = "" if (not raw or raw.endswith("\n")) else "\n"
            newline = "" if not raw else "\n"
            content = f'{raw}{sep}{newline}[tui]\ncopy_on_select = "always"\n'
        else:
            section_end = len(lines)
            for j in range(tui_idx + 1, len(lines)):
                if re.match(r"^\s*\[", lines[j]):
                    section_end = j
                    break

            replaced = False
            for j in range(tui_idx + 1, section_end):
                if re.match(r"^\s*copy_on_select\s*=", lines[j]):
                    lines[j] = 'copy_on_select = "always"\n'
                    replaced = True
                    break

            if not replaced:
                lines.insert(tui_idx + 1, 'copy_on_select = "always"\n')

            content = "".join(lines)

    fd, tmp_name = tempfile.mkstemp(dir=config_path.parent, prefix=".config.toml.")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(content)
        os.chmod(tmp_name, 0o600)
        os.replace(tmp_name, config_path)
    except Exception:
        if os.path.exists(tmp_name):
            os.unlink(tmp_name)
        raise
  '';
in
{
  home.activation.ensureCodexCopyOnSelect = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ "$(id -u)" -ne 0 ]; then
      run ${pkgs.python3}/bin/python3 ${ensureCodexCopyOnSelect} \
        "${config.home.homeDirectory}/.codex/config.toml"
    fi
  '';
}
