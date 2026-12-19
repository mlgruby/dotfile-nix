# darwin/homebrew.nix
#
# Wires nix-homebrew into nix-darwin and composes common Homebrew packages with
# profile-specific overrides.
#
# Shared package lists live under darwin/homebrew-packages/. Profile overrides
# live in darwin/profiles/. Ownership policy lives in docs/guides/.
{
  lib,
  pkgs,
  userConfig,
  ...
}:
let
  homebrewLib = import ./lib/homebrew.nix;
  profileName = userConfig.profile or "personal";
  common = import ./profiles/common.nix;
  profile = import (./profiles + "/${profileName}.nix");
  taps = builtins.map (
    tap:
    if builtins.isString tap then
      {
        name = tap;
        trusted = true;
      }
    else
      tap
  ) (homebrewLib.composeList common.taps profile.extraTaps profile.removeTaps);
  brews = homebrewLib.composeList common.brews profile.extraBrews profile.removeBrews;
  casks = homebrewLib.composeList common.casks profile.extraCasks profile.removeCasks;
  zapfastLogo = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/crmne/zapfast/v0.22.1/docs/assets/images/logo.svg";
    hash = "sha256-TJrA1XbQePMnPYobfr5zwo1kylCDii/CH6Q559y54kI=";
  };
  whatsappApp = pkgs.stdenv.mkDerivation {
    pname = "whatsapp-zapfast-launcher";
    version = "1.0";
    dontUnpack = true;
    nativeBuildInputs = [
      pkgs.librsvg
      pkgs.libicns
    ];
    buildPhase = ''
      runHook preBuild
      "$CC" -O2 -x c - -o WhatsApp <<'EOF'
      #include <unistd.h>
      int main(void) {
        execl("/usr/bin/open", "open", "-a", "/Applications/ZapFast.app", (char *)0);
        return 1;
      }
      EOF
      for size in 16 32 128 256 512; do
        rsvg-convert -w "$size" -h "$size" "${zapfastLogo}" -o "icon_''${size}.png"
      done
      png2icns AppIcon.icns icon_16.png icon_32.png icon_128.png icon_256.png icon_512.png
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      app="$out/Applications/WhatsApp.app"
      mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
      install -m 755 WhatsApp "$app/Contents/MacOS/WhatsApp"
      install -m 644 AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
      cat > "$app/Contents/Info.plist" <<'EOF'
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
        <key>CFBundleDevelopmentRegion</key>
        <string>en</string>
        <key>CFBundleDisplayName</key>
        <string>WhatsApp</string>
        <key>CFBundleExecutable</key>
        <string>WhatsApp</string>
        <key>CFBundleIconFile</key>
        <string>AppIcon</string>
        <key>CFBundleIdentifier</key>
        <string>org.nixos.zapfast-whatsapp-launcher</string>
        <key>CFBundleInfoDictionaryVersion</key>
        <string>6.0</string>
        <key>CFBundleName</key>
        <string>WhatsApp</string>
        <key>CFBundlePackageType</key>
        <string>APPL</string>
        <key>CFBundleShortVersionString</key>
        <string>1.0</string>
        <key>LSApplicationCategoryType</key>
        <string>public.app-category.social-networking</string>
      </dict>
      </plist>
      EOF
      runHook postInstall
    '';
  };
in
{
  nix-homebrew = {
    # Install Homebrew under the default prefix
    enable = true;

    # Set Homebrew owner
    user = userConfig.username;

    # Handle existing Homebrew installations
    autoMigrate = true;

    # Custom taps are composed declaratively below, but remain mutable because
    # their Git repositories are not pinned as flake inputs.
    mutableTaps = true;

    # Disable nix-homebrew's `eval "$(brew shellenv)"` in /etc/zshrc (~51ms per
    # shell spawn). Home Manager sets the static /opt/homebrew environment
    # variables and PATH/fpath directly in zsh.nix with zero subshell overhead.
    enableZshIntegration = false;
  };

  # Homebrew packages configuration
  homebrew = {
    enable = true;

    # Configure taps
    taps = taps;

    onActivation = {
      # Keep rebuilds deterministic and avoid Homebrew cask API fetch failures
      # during nix-darwin activation. Use the `update` alias for explicit
      # Homebrew updates/upgrades.
      autoUpdate = false;
      upgrade = false;
      # Treat the composed Nix package lists as the source of truth. Packages
      # removed from those lists are uninstalled on the next rebuild, while
      # application preferences and user data are preserved.
      cleanup = "uninstall";
      extraEnv = {
        HOMEBREW_NO_ENV_HINTS = "1";
        HOMEBREW_NO_REQUIRE_TAP_TRUST = "1";
      };
    };

    # Compose common + profile-specific package lists.
    brews = brews;
    casks = casks;

    # Global options
    global = {
      autoUpdate = false;
      brewfile = true;
    };

    # Mac App Store apps
    masApps = common.masApps // profile.masApps;
  };

  # Expose a Nix-managed WhatsApp.app launcher in /Applications/Nix Apps so
  # Spotlight finds "WhatsApp" while ZapFast.app stays untouched for Homebrew.
  environment.systemPackages = lib.optionals (builtins.elem "crmne/tap/zapfast" casks) [
    whatsappApp
  ];
}
