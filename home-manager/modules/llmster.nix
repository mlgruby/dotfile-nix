# home-manager/modules/llmster.nix
#
# LM Studio headless daemon (llmster) and lms CLI.
#
# Bootstraps the pinned darwin-arm64 release into ~/.lmstudio without touching
# Nix-managed shell RC files or registering a launchd service. Run `lms-up` on
# demand so idle memory stays clean, and run `lms-down` when finished.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.llmster;
  isDarwinArm64 = pkgs.stdenv.hostPlatform.system == "aarch64-darwin";
  artifactUrl = "https://llmster.lmstudio.ai/download/${cfg.version}-darwin-arm64.full.tar.gz";

  installLlmster = pkgs.writeShellScript "llmster-install" ''
    set -euo pipefail

    export PATH="${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.curl
        pkgs.gawk
        pkgs.gnugrep
        pkgs.gnutar
        pkgs.gzip
      ]
    }:$PATH"

    force=0
    if [ "''${1:-}" = "--force" ]; then
      force=1
    elif [ "$#" -gt 0 ]; then
      echo "Usage: llmster-install [--force]" >&2
      exit 2
    fi

    lmstudio_home="$HOME/.lmstudio"
    if [ -f "$HOME/.lmstudio-home-pointer" ]; then
      pointer="$(cat "$HOME/.lmstudio-home-pointer")"
      if [ -n "$pointer" ]; then
        lmstudio_home="$pointer"
      fi
    fi

    stamp_file="$lmstudio_home/.nix-llmster-version"
    lms_bin="$lmstudio_home/bin/lms"
    expected_version="${cfg.version}"
    expected_sha512="${cfg.sha512}"

    if [ "$force" -eq 0 ] && [ -x "$lms_bin" ] && [ -f "$stamp_file" ] && [ "$(cat "$stamp_file")" = "$expected_version" ]; then
      exit 0
    fi

    if [ -x "$lms_bin" ] && "$lms_bin" daemon status 2>/dev/null | grep -qi "running"; then
      echo "llmster daemon is currently running; run 'lms-down' before reinstalling/upgrading." >&2
      exit 1
    fi

    tmp_dir="$(mktemp -d)"
    trap 'rm -rf "$tmp_dir"' EXIT

    archive="$tmp_dir/llmster.tar.gz"
    echo "Downloading llmster $expected_version (darwin-arm64)..."
    curl -fsSL "${artifactUrl}" -o "$archive"

    actual_sha512="$(sha512sum "$archive" | awk '{print $1}')"
    if [ "$actual_sha512" != "$expected_sha512" ]; then
      echo "ERROR: sha512 mismatch for ${artifactUrl}" >&2
      echo "  want: $expected_sha512" >&2
      echo "  got:  $actual_sha512" >&2
      exit 1
    fi

    tar -xzf "$archive" -C "$tmp_dir"
    if [ ! -x "$tmp_dir/llmster" ]; then
      echo "ERROR: bootstrap binary not found at $tmp_dir/llmster" >&2
      exit 1
    fi

    echo "Bootstrapping llmster into $lmstudio_home..."
    LMS_BOOTSTRAP_INSTALL_SH=1 "$tmp_dir/llmster" bootstrap

    mkdir -p "$lmstudio_home"
    printf '%s\n' "$expected_version" > "$stamp_file"
    echo "Installed llmster $expected_version ($lms_bin)."
  '';

  llmsterInstallBin = pkgs.writeShellScriptBin "llmster-install" ''
    exec "${installLlmster}" "$@"
  '';
in
{
  options.programs.llmster = {
    enable = lib.mkEnableOption "LM Studio headless daemon (llmster) and lms CLI";

    version = lib.mkOption {
      type = lib.types.str;
      default = "0.1.5-1";
      description = "Pinned llmster release version from https://lmstudio.ai/install.sh.";
    };

    sha512 = lib.mkOption {
      type = lib.types.str;
      default = "fa8a343c387d6db3f65df42cc6b6ef2f6e050d26506138e34e0d4266665759853a69b103c1028435ed3d15a3f35262bd80d13d41306062b8fe23e93862871e2e";
      description = "Expected SHA-512 hex digest of the pinned darwin-arm64 tarball.";
    };

    bindAddress = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Default bind address for `lms-up` (keep localhost-only by default).";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 1234;
      description = "Default HTTP API port for `lms-up`.";
    };

    ttlSeconds = lib.mkOption {
      type = lib.types.int;
      default = 1800;
      description = "Default idle auto-unload TTL (seconds) when `lms-up` loads a model.";
    };

    defaultModel = lib.mkOption {
      type = lib.types.str;
      default = "qwen4-35b-a3b-mlx";
      description = "Default model key loaded by `lms-up` (with no arguments) and `pi-local`.";
    };

    defaultContextLength = lib.mkOption {
      type = lib.types.int;
      default = 65536;
      description = "Default context length passed by `lms-up` and exported to Pi's lmstudio provider.";
    };

    defaultParallel = lib.mkOption {
      type = lib.types.int;
      default = 1;
      description = "Default parallel slot count passed by `lms-up` (keep low on 48 GB for context headroom).";
    };
  };

  config = lib.mkIf (cfg.enable && isDarwinArm64) {
    home.packages = [ llmsterInstallBin ];

    # Download and bootstrap the pinned release on activation without putting
    # the ~981 MB tarball in /nix/store or touching shell RC files.
    home.activation.installLlmster = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ "$(id -u)" -ne 0 ]; then
        if ! run "${installLlmster}"; then
          echo "warning: llmster bootstrap failed (offline or daemon running); run 'llmster-install' to retry" >&2
        fi
      fi
    '';

    # Add ~/.lmstudio/bin (or pointer target) to PATH and provide on-demand
    # start/stop/status helpers without enabling launchd.
    programs.zsh.initContent = lib.mkAfter ''
      _lmstudio_home="$HOME/.lmstudio"
      if [ -f "$HOME/.lmstudio-home-pointer" ]; then
        _lmstudio_ptr="$(cat "$HOME/.lmstudio-home-pointer")"
        [ -n "$_lmstudio_ptr" ] && _lmstudio_home="$_lmstudio_ptr"
        unset _lmstudio_ptr
      fi
      export PATH="$_lmstudio_home/bin:$PATH"
      unset _lmstudio_home

      lms-up() {
        if ! command -v lms >/dev/null 2>&1; then
          echo "lms not installed yet; run 'llmster-install' first." >&2
          return 1
        fi
        lms daemon up || return $?
        lms server start --port ${toString cfg.port} --bind ${lib.escapeShellArg cfg.bindAddress} || return $?

        local model=${lib.escapeShellArg cfg.defaultModel}
        if [ "$#" -gt 0 ]; then
          model="$1"
          shift
        fi

        if lms ps 2>/dev/null | awk -v m="$model" '$1 == m || $2 == m { found=1 } END { exit !found }'; then
          echo "$model is already loaded (run 'lms unload $model' first to change load options)."
          return 0
        fi

        if [ "$#" -gt 0 ]; then
          lms load "$model" --ttl ${toString cfg.ttlSeconds} "$@"
        else
          lms load "$model" \
            --context-length ${toString cfg.defaultContextLength} \
            --parallel ${toString cfg.defaultParallel} \
            --ttl ${toString cfg.ttlSeconds}
        fi
      }

      pi-local() {
        lms-up || return $?
        pi --model "lmstudio/${cfg.defaultModel}" --thinking high "$@"
      }

      lms-down() {
        if ! command -v lms >/dev/null 2>&1; then
          echo "lms not installed." >&2
          return 1
        fi
        lms server stop || true
        lms daemon down
      }

      lms-status() {
        if ! command -v lms >/dev/null 2>&1; then
          echo "lms not installed." >&2
          return 1
        fi
        lms daemon status || true
        lms server status || true
        lms ps || true
      }
    '';
  };
}
