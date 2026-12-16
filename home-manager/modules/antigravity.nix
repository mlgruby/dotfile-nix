# home-manager/modules/antigravity.nix
#
# Antigravity (Google) custom statusline configuration.
#
{
  config,
  lib,
  pkgs,
  ...
}:
let
  settingsFile = "${config.home.homeDirectory}/.gemini/antigravity-cli/settings.json";
  statuslinePath = "${config.home.homeDirectory}/.gemini/antigravity-cli/statusline.sh";
in
{
  programs.antigravity-cli.enable = true;
  # CodexBar requires the official `agy usage --json` command (1.5.22+).
  # Drop this override when the pinned nixpkgs carries a compatible version.
  programs.antigravity-cli.package = lib.mkIf (pkgs.stdenv.hostPlatform.system == "aarch64-darwin") (
    pkgs.antigravity-cli.overrideAttrs (_: {
      version = "1.5.30";
      src = pkgs.fetchurl {
        url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.30-6546581994995712/darwin-arm/cli_mac_arm64.tar.gz";
        sha256 = "c211043dbfdc7883dd93be668cddb0677fb95ddfeaeb5a14a732016c8755bb5e";
      };
    })
  );

  home.file.".gemini/antigravity-cli/statusline.sh" = {
    source = ./antigravity/statusline.sh;
    executable = true;
  };

  home.activation.configureAntigravityStatusline = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "$(dirname "${settingsFile}")"
    if [ ! -s "${settingsFile}" ]; then
      printf '%s\n' '{}' > "${settingsFile}"
    fi

    tmp="$(mktemp)"
    ${pkgs.jq}/bin/jq '
      .statusLine = {
        "type": "command",
        "command": "${statuslinePath}",
        "enabled": true
      }
    ' "${settingsFile}" > "$tmp"
    install -m 600 "$tmp" "${settingsFile}"
    rm -f "$tmp"
  '';
}
