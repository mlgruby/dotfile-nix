# home-manager/modules/pi.nix
#
# Pi Coding Agent configuration and model providers.
#
# Pi reads settings from ~/.pi/agent/settings.json and custom model providers
# from ~/.pi/agent/models.json. Keep provider plumbing here so shell aliases
# only select a provider/model and do not carry fragile JSON or endpoint details.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  json = pkgs.formats.json { };

  # Gruvbox Dark Hard palette matching Stylix's system-wide theme
  # (`gruvbox-dark-hard.yaml`).
  gruvboxTheme = json.generate "pi-gruvbox-theme.json" {
    "$schema" = "https://pi.dev/schemas/theme.schema.json";
    name = "gruvbox";
    appearance = "dark";
    vars = {
      bg0 = "#1d2021";
      bg1 = "#282828";
      bg2 = "#3c3836";
      bg3 = "#504945";
      bg4 = "#665c54";
      muted = "#a89984";
      fg = "#ebdbb2";
      fgDim = "#bdae93";
      red = "#fb4934";
      orange = "#fe8019";
      yellow = "#fabd2f";
      green = "#b8bb26";
      aqua = "#8ec07c";
      blue = "#83a598";
      purple = "#d3869b";
      selectedBg = "#3c3836";
      userBg = "#2c3531";
      customBg = "#372d33";
      pendingBg = "#282828";
      successBg = "#293325";
      errorBg = "#3c2725";
      searchBg = "#443a24";
    };
    colors = {
      accent = "yellow";
      border = "blue";
      borderAccent = "orange";
      borderMuted = "bg3";
      success = "green";
      error = "red";
      warning = "orange";
      muted = "muted";
      dim = "bg4";
      text = "fg";
      thinkingText = "fgDim";
      selectedBg = "selectedBg";
      scrollbarTrack = "bg2";
      scrollbarThumb = "bg4";
      searchMatchBg = "searchBg";
      searchMatchText = "yellow";
      userMessageBg = "userBg";
      userMessageText = "fg";
      customMessageBg = "customBg";
      customMessageText = "fg";
      customMessageLabel = "purple";
      toolPendingBg = "pendingBg";
      toolSuccessBg = "successBg";
      toolErrorBg = "errorBg";
      toolTitle = "fg";
      toolOutput = "fgDim";
      mdHeading = "yellow";
      mdLink = "blue";
      mdLinkUrl = "muted";
      mdCode = "aqua";
      mdCodeBlock = "green";
      mdCodeBlockBorder = "bg3";
      mdQuote = "fgDim";
      mdQuoteBorder = "bg4";
      mdHr = "bg3";
      mdListBullet = "orange";
      toolDiffAdded = "green";
      toolDiffRemoved = "red";
      toolDiffContext = "muted";
      syntaxComment = "bg4";
      syntaxKeyword = "red";
      syntaxFunction = "green";
      syntaxVariable = "blue";
      syntaxString = "yellow";
      syntaxNumber = "purple";
      syntaxType = "aqua";
      syntaxOperator = "orange";
      syntaxPunctuation = "fgDim";
      thinkingOff = "bg4";
      thinkingMinimal = "muted";
      thinkingLow = "blue";
      thinkingMedium = "aqua";
      thinkingHigh = "yellow";
      thinkingXhigh = "orange";
      thinkingMax = "red";
      bashMode = "green";
    };
    export = {
      pageBg = "bg0";
      cardBg = "bg1";
      infoBg = "searchBg";
    };
  };
in
{
  home.file.".pi/agent/themes/gruvbox.json".source = gruvboxTheme;

  programs.pi-coding-agent = {
    enable = true;
    mutableSettings = true;
    extraPackages = [ pkgs.nodejs ];

    settings = {
      "$schema" = "https://pi.dev/schemas/settings.schema.json";
      defaultProvider = "fireworks";
      defaultModel = "accounts/fireworks/models/deepseek-v4p1-flash-1214";
      defaultThinkingLevel = "medium";
      theme = "gruvbox";
      tuiMode = "regular";
      # pi-mcp-adapter registers /mcp, so Pi's built-in MCP extension must stay off.
      extensions = [ "-builtin:mcp" ];
      packages = [
        "npm:statusline-pi"
        "npm:pi-web-access"
        "npm:cc-safety-net"
        "npm:pi-mcp-adapter"
        "npm:pi-subagents"
        "npm:@juicesharp/rpiv-ask-user-question"
        "npm:@juicesharp/rpiv-todo"
        "npm:@dietrichgebert/ponytail"
        "npm:pi-btw"
      ];
    }
    // lib.optionalAttrs config.programs.llmster.enable {
      compaction.modelOverrides."lmstudio/${config.programs.llmster.defaultModel}" = {
        reserveTokens = 16384;
        keepRecentTokens = 16384;
      };
    };

    models.providers = {
      fireworks = {
        baseUrl = "https://api.fireworks.ai/inference";
        api = "anthropic-messages";
        models = [
          {
            id = "accounts/fireworks/models/deepseek-v4p1-flash-1214";
            name = "DeepSeek V4.1 Flash 1214";
            reasoning = true;
            input = [
              "text"
              "image"
            ];
            contextWindow = 1048576;
            maxTokens = 384000;
            cost = {
              input = 0.15;
              output = 0.6;
              cacheRead = 0.003;
              cacheWrite = 0;
            };
            compat = {
              allowEmptySignature = true;
              sendSessionAffinityHeaders = true;
              supportsEagerToolInputStreaming = false;
              supportsCacheControlOnTools = false;
              supportsLongCacheRetention = false;
              forceAdaptiveThinking = true;
            };
          }
        ];
      };
    }
    // lib.optionalAttrs config.programs.llmster.enable {
      lmstudio = {
        baseUrl = "http://${config.programs.llmster.bindAddress}:${toString config.programs.llmster.port}/v1";
        api = "openai-completions";
        apiKey = "lm-studio";
        models = [
          {
            id = config.programs.llmster.defaultModel;
            name = "Qwen4 35B-A3B MLX (Local)";
            reasoning = true;
            input = [ "text" ];
            contextWindow = config.programs.llmster.defaultContextLength;
            maxTokens = 8192;
            cost = {
              input = 0;
              output = 0;
              cacheRead = 0;
              cacheWrite = 0;
            };
            compat = {
              supportsDeveloperRole = false;
              supportsReasoningEffort = true;
              maxTokensField = "max_tokens";
            };
          }
        ];
      };
    };
  };
}
