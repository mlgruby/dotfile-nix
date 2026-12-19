# home-manager/modules/karabiner/default.nix
#
# Karabiner-Elements keyboard customization
#
# Purpose:
# - Provides custom keyboard shortcuts for application launching
# - Manages Karabiner-Elements configuration
# - Creates consistent keyboard behavior across apps
#
# Features:
# - Custom key mappings
# - Complex modifications
# - Device-specific settings
# - Profile management
#
# Shortcuts:
# - Command + Shift + 4     -> Capture screenshot to file + clipboard
# - Command + Shift + Enter -> Herdr (Herdr.app; passes through inside Herdr for pane.zoom)
# - Command + Shift + U     -> Ghostty (Terminal)
# - Command + Shift + I     -> IntelliJ IDEA
# - Command + Shift + P     -> PyCharm
# - Command + Shift + S     -> Slack
# - Command + Shift + K     -> Claude
# - Command + Shift + X     -> Codex
# - Command + Shift + D     -> Beekeeper Studio
# - Command + Shift + A     -> Calendar
# - Command + Shift + G     -> Google Chrome
# - Command + Shift + B     -> Brave Browser
#
# Integration:
# - Works with macOS application management
# - Compatible with other keyboard customizations
# - Supports multiple profiles and devices
#
# Note:
# - Requires Karabiner-Elements to be installed via Homebrew casks
# - Configuration stored in ~/.config/karabiner/
# - Written as a regular writable file (0600) via activation because Karabiner refuses symlinks
{ lib, pkgs, ... }:
let
  karabinerConfig = pkgs.writeText "karabiner.json" (
    builtins.toJSON {
      global = {
        check_for_updates_on_startup = true;
        show_in_menu_bar = true;
        show_profile_name_in_menu_bar = false;
      };
      preferences = {
        keyboard_type_if_empty = "iso";
      };
      profiles = [
        {
          name = "Default";
          selected = true;
          simple_modifications = [ ];
          virtual_hid_keyboard = {
            keyboard_type_v2 = "iso";
          };
          complex_modifications = {
            parameters = {
              "basic.simultaneous_threshold_milliseconds" = 50;
            };
            rules = [
              {
                description = "Capture screenshot to ~/Screenshots and copy absolute path to clipboard with Command + Shift + 4";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "4";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "$HOME/bin/capture-and-copy-screenshot";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open Herdr with Command + Shift + Enter (unless already focused)";
                manipulators = [
                  {
                    type = "basic";
                    conditions = [
                      {
                        type = "frontmost_application_unless";
                        bundle_identifiers = [ "^dev\\.herdr\\.app$" ];
                      }
                    ];
                    from = {
                      key_code = "return_or_enter";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"Herdr\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open Ghostty with Command + Shift + U";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "u";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"Ghostty\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open Claude with Command + Shift + K";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "k";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"Claude\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open IntelliJ with Command + Shift + I";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "i";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"IntelliJ IDEA\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open PyCharm with Command + Shift + P";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "p";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"PyCharm\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open Slack with Command + Shift + S";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "s";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"Slack\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open Codex with Command + Shift + X";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "x";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"Codex\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open Beekeeper Studio with Command + Shift + D";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "d";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"Beekeeper Studio\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open Calendar with Command + Shift + A";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "a";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"Calendar\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open Google Chrome with Command + Shift + G";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "g";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"Google Chrome\" to activate'";
                      }
                    ];
                  }
                ];
              }
              {
                description = "Open Brave Browser with Command + Shift + B";
                manipulators = [
                  {
                    type = "basic";
                    from = {
                      key_code = "b";
                      modifiers = {
                        mandatory = [
                          "command"
                          "shift"
                        ];
                        optional = [ "any" ];
                      };
                    };
                    to = [
                      {
                        shell_command = "osascript -e 'tell application \"Brave Browser\" to activate'";
                      }
                    ];
                  }
                ];
              }
              /*
                {
                  description = "Open Antigravity with Command + Shift + N";
                  manipulators = [
                    {
                      type = "basic";
                      from = {
                        key_code = "n";
                        modifiers = {
                          mandatory = [
                            "command"
                            "shift"
                          ];
                          optional = [ "any" ];
                        };
                      };
                      to = [
                        {
                          shell_command = "osascript -e 'tell application \"Antigravity\" to activate'";
                        }
                      ];
                    }
                  ];
                }
              */
            ];
          };
        }
      ];
    }
  );
in
{
  home.activation.ensureKarabinerConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "$HOME/.config/karabiner"
    chmod 700 "$HOME/.config/karabiner"
    if [ -L "$HOME/.config/karabiner/karabiner.json" ]; then
      rm -f "$HOME/.config/karabiner/karabiner.json"
    fi
    install -m 600 "${karabinerConfig}" "$HOME/.config/karabiner/karabiner.json"
  '';
}
