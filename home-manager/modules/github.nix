# home-manager/modules/github.nix
#
# GitHub CLI Configuration
#
# Purpose:
# - Sets up GitHub CLI aliases
# - Configures common workflows
#
# Aliases:
# - Pull Requests
# - Issues
# - Repositories
# - Workflows
#
# Integration:
# - Works with git.nix
# - Uses GitHub username from config
#
# Note:
# - Auth via 'gh auth login'
# - Additional git config in git.nix
{
  config,
  lib,
  pkgs,
  ...
}:
let
  ghConfig = (pkgs.formats.yaml { }).generate "gh-config.yml" (
    { version = "1"; } // config.programs.gh.settings
  );
in
{
  programs.gh = {
    enable = true;
    settings = {
      # Use SSH for better security and no password prompts
      git_protocol = "ssh";
      # Default editor for PR/Issue descriptions
      editor = "nvim";
    };
  };

  # Home Manager's gh module symlinks ~/.config/gh/config.yml into /nix/store,
  # which causes `gh auth login` and `gh config set` to fail with permission
  # denied. Manage it as a writable file seeded with the Nix defaults instead.
  xdg.configFile."gh/config.yml".enable = false;

  home.activation.ensureGhMutableConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    gh_config="${config.xdg.configHome}/gh/config.yml"
    mkdir -p "$(dirname "$gh_config")"
    if [ -L "$gh_config" ]; then
      rm -f "$gh_config"
    fi
    if [ ! -e "$gh_config" ]; then
      install -m 600 "${ghConfig}" "$gh_config"
    fi
  '';

  # Custom GitHub Workflow Functions moved to zsh.nix

  # GitHub command aliases live under aliases/
}
