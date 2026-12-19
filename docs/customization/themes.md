# Theme Customization

Guide to customizing the visual appearance of your system and applications.

## Terminal Appearance

### Ghostty Theme

```nix
# home-manager/modules/ghostty.nix
{
  xdg.configFile."ghostty/config".text = ''
    theme = "Gruvbox Dark Hard"
    background-opacity = 0.92
    background-blur-radius = 20
    font-family = "JetBrainsMono NFM"
    font-size = 16
  '';
}
```

### Starship Prompt

```nix
# home-manager/modules/starship.nix
{
  programs.starship = {
    enable = true;
    settings = {
      add_newline = true;
      
      character = {
        success_symbol = "[➜](bold green)";
        error_symbol = "[➜](bold red)";
      };
      
      git_branch = {
        style = "bold purple";
        symbol = " ";
      };
      
      directory = {
        style = "bold cyan";
        truncation_length = 3;
      };
    };
  };
}
```

## Shell Customization

### ZSH Theme

```nix
# home-manager/modules/zsh.nix
{
  programs.zsh = {
    enable = true;
    enableAutosuggestions = true;
    enableSyntaxHighlighting = true;
    
    initExtra = ''
      # Shell appearance settings
      export TERM="xterm-256color"
      
      # History appearance
      export HISTSIZE=10000
      export SAVEHIST=10000
      
      # Directory colors
      eval "$(dircolors)"
    '';
  };
}
```

## Application Themes

### LazyGit Theme

```nix
# home-manager/modules/lazygit.nix
{
  programs.lazygit = {
    enable = true;
    settings = {
      gui = {
        theme = {
          lightTheme = false;
          activeBorderColor = ["green" "bold"];
          inactiveBorderColor = ["white"];
          selectedLineBgColor = ["default"];
        };
      };
    };
  };
}
```

### Ghostty Theme

```nix
# home-manager/modules/ghostty.nix
{
  xdg.configFile."ghostty/config".text = ''
    theme = Gruvbox Dark Hard
    font-family = "JetBrainsMono Nerd Font"
    font-size = 12
    background-opacity = 0.85
    background-blur = 20
  '';
}
```

## System Appearance

### macOS Theme Settings

```nix
# darwin/configuration.nix
{
  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";  # Dark mode
      AppleHighlightColor = "0.847059 0.847059 0.862745";
    };
    
    dock = {
      autohide = true;
      orientation = "bottom";
      tilesize = 48;
    };
    
    finder = {
      AppleShowAllFiles = true;
      ShowPathbar = true;
      ShowStatusBar = true;
    };
  };
}
```

## Font Configuration

### System Fonts

```nix
# darwin/configuration.nix
{
  fonts = {
    fontDir.enable = true;
    fonts = with pkgs; [
      (nerdfonts.override {
        fonts = [
          "JetBrainsMono"
          "FiraCode"
          "Hack"
        ];
      })
    ];
  };
}
```

## Best Practices

1. **Color Schemes**
   - Use consistent colors across applications
   - Consider light/dark mode compatibility
   - Document color values for reference

2. **Font Management**
   - Use Nerd Fonts for icons support
   - Maintain consistent font sizes
   - Consider font fallbacks

3. **Theme Organization**
   - Group related theme settings
   - Use variables for common values
   - Document theme dependencies
