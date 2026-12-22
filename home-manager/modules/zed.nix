# Zed.app is installed by Homebrew. Home Manager provides portable defaults
# while Zed's settings, credentials and per-machine overrides remain writable.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  extensions = [
    "csv"
    "docker-compose"
    "dockerfile"
    "git-firefly"
    "gruvbox-material"
    "html"
    "kotlin"
    "log"
    "make"
    "material-icon-theme"
    "nix"
    "proto"
    "python-requirements"
    "rainbow-csv"
    "sql"
    "terraform"
    "toml"
    "xml"
  ];
  settings = (pkgs.formats.json { }).generate "zed-default-settings.json" (
    {
      ui_font_family = "Hack Nerd Font Mono";
      ui_font_size = 16;
      buffer_font_family = "JetBrainsMono Nerd Font";
      buffer_font_size = 15;
      base_keymap = "JetBrains";
      disable_ai = true;
      project_panel.dock = "left";
      tabs = {
        file_icons = true;
        git_status = true;
      };
      title_bar = {
        button_layout = "platform_default";
        show_branch_status_icon = false;
      };
      telemetry = {
        diagnostics = false;
        metrics = false;
        anthropic_retention = false;
      };
      theme = {
        mode = "system";
        light = "Gruvbox Dark";
        dark = "Gruvbox Material";
      };
      icon_theme = {
        mode = "system";
        light = "Zed (Default)";
        dark = "Material Icon Theme";
      };
      auto_install_extensions = lib.genAttrs extensions (_: true);

      # Skip heavy Rust, Python and Nix build/cache folders while keeping Zed's standard exclusions.
      file_scan_exclusions = [
        "**/.git"
        "**/.svn"
        "**/.hg"
        "**/CVS"
        "**/.DS_Store"
        "**/Thumbs.db"
        "**/.classpath"
        "**/.settings"
        "**/target"
        "**/__pycache__"
        "**/.pytest_cache"
        "**/.venv"
        "**/result"
      ];

      # Use the nixd binary managed by Home Manager instead of missing nil.
      languages.Nix.language_servers = [
        "nixd"
        "!nil"
      ];

      # Registry identifiers only. Authentication and server configuration are
      # local to Zed/the external agent, and are never imported during Nix evaluation.
      agent_servers = {
        claude-acp.type = "registry";
        codex-acp.type = "registry";
      };
    }
    # Preserve the existing work preference without enabling broad trust on a
    # new personal machine.
    // lib.optionalAttrs config.homelab.profile.isWork {
      session.trust_all_worktrees = true;
    }
  );
in
{
  stylix.targets.zed.enable = false;

  home.activation.ensureZedSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ "$(id -u)" -ne 0 ] &&
      { [ -x /Applications/Zed.app/Contents/MacOS/zed ] ||
        [ -x "${config.home.homeDirectory}/Applications/Zed.app/Contents/MacOS/zed" ]; }; then
      run ${pkgs.python3}/bin/python3 ${./zed/merge-settings.py} \
        ${settings} "${config.xdg.configHome}/zed/settings.json"
    fi
  '';
}
