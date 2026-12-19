# darwin/configuration.nix
#
# Main nix-darwin configuration file that manages system-level settings for macOS.
#
# Purpose:
# - Provides system-wide configuration for macOS
# - Manages development environment setup
# - Handles system activation and initialization
#
# Key components:
# 1. System Configuration:
# - Architecture settings (aarch64-darwin)
# - Hostname and user wiring
# - Security settings (TouchID, sudo)
#
# 2. Package Management:
# - System-wide package installation via Nix
#   - Core system utilities (curl, wget, gnutls)
#   - Build dependencies (openssl, readline, sqlite, zlib)
#
# 3. macOS Integration:
# - TouchID for sudo
# - Nix application bundles in /Applications/Nix Apps
#
# 4. Development Environment:
# Post-activation scripts:
# - Xcode Command Line Tools validation
# - Default browser setup
#
# 5. Security:
# - TouchID/password authentication for sudo
#
# Integration:
# - Works with home-manager for user config
# - Supports Homebrew via homebrew.nix
# - Manages Nix and system packages
#
# Note:
# - Requires Xcode Command Line Tools
# - Some features need manual intervention
# - Check activation script output for status
# - System configuration is validated during build
# - Hostname must be valid (letters, numbers, hyphens only)
{
  config,
  lib,
  pkgs,
  userConfig,
  ...
}:
{
  # Set correct GID for nixbld group
  ids.gids.nixbld = 350;

  # System-wide packages installed via Nix
  environment.systemPackages = [
    # macOS Integration - REMOVED deprecated Apple SDK frameworks
    # These stubs do nothing and will be removed in Nixpkgs 25.11
    # pkgs.darwin.apple_sdk.frameworks.SystemConfiguration
    # pkgs.darwin.apple_sdk.frameworks.CoreServices
    # pkgs.darwin.apple_sdk.frameworks.Security
    pkgs.darwin.cctools

    # Core Utilities
    # Essential command-line tools
    pkgs.curl # URL data transfer
    pkgs.wget # File retrieval
    pkgs.gnutls # TLS/SSL support
    # Build Environment
    # Required for compiling Python and other software
    pkgs.openssl # Cryptography
    pkgs.readline # Line editing
    pkgs.sqlite # Database
    pkgs.zlib # Compression
  ];

  # Networking Configuration
  networking = {
    hostName = userConfig.hostname;
    computerName = userConfig.hostname;
    localHostName = userConfig.hostname;
  };

  # Application Management & System Configuration
  # nix-darwin synchronizes GUI applications into /Applications/Nix Apps.
  # This makes apps appear in Spotlight and Finder
  system = {
    activationScripts = {
      preActivation.text = lib.mkAfter ''
        if ! xcode-select -p &> /dev/null; then
          echo "⚠️  Xcode Command Line Tools not found" >&2
          echo "Please install them using: xcode-select --install" >&2
          exit 1
        fi
      '';

      # nix-darwin skips user LaunchAgent cleanup when launchd.user.agents is empty ({}).
      # Ensure any previously generated org.nixos.* user LaunchAgents are unloaded and removed.
      postActivation.text = lib.mkAfter ''
        if [[ ! -v DRY_RUN ]]; then
          user_home="/Users/${userConfig.username}"
          for plist in "$user_home"/Library/LaunchAgents/org.nixos.*.plist; do
            [[ -e "$plist" ]] || continue
            echo "removing orphaned user service $(basename "$plist" .plist)" >&2
            launchctl asuser "$(id -u -- ${userConfig.username})" sudo --user=${userConfig.username} -- launchctl unload "$plist" 2>/dev/null || true
            rm -f "$plist"
          done
        fi
      '';
    };

    # System state version
    stateVersion = 4;

    # Set the primary user for nix-darwin
    primaryUser = userConfig.username;
  };

  # Platform architecture
  # nixpkgs.hostPlatform = "aarch64-darwin";

  # Security Configuration
  # Enable TouchID for sudo authentication
  security.pam.services.sudo_local.touchIdAuth = true;

  # System Configuration Validation
  # Ensure critical components are properly set up
  assertions = [
    # Verify architecture setting
    {
      assertion = pkgs.stdenv.hostPlatform.system == "aarch64-darwin";
      message = "This configuration is only for Apple Silicon Macs";
    }
    # Verify Nix daemon is enabled
    {
      assertion = config.nix.enable;
      message = "Nix daemon must be enabled for this configuration";
    }
  ];

  # Stylix System-wide Theming
  # Replaces manual theme configurations across applications
  stylix = {
    enable = true;
    enableReleaseChecks = false; # Stylix release metadata currently lags nix-darwin.

    # Gruvbox Dark theme (matches your current manual configs)
    base16Scheme = "${pkgs.base16-schemes}/share/themes/gruvbox-dark-hard.yaml";

    # Generate a simple dark wallpaper from theme colors
    image = config.lib.stylix.pixel "base00";

    # Font configuration (Homebrew fonts with minimal Nix packages for Stylix)
    fonts = {
      monospace = {
        # Use minimal Nix package for Stylix compatibility, but rely on Homebrew for actual fonts
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono NFM";
      };
      sansSerif = {
        package = pkgs.inter;
        name = "Inter";
      };
      serif = {
        package = pkgs.source-serif;
        name = "Source Serif 4";
      };
    };
  };
}
