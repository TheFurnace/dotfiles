# Installs `dotfiles-setup-shell` into the Home Manager profile: a root-only
# helper that registers Nix-managed shells in /etc/shells and updates the
# user's login shell on standalone (non-NixOS) Linux / WSL.
{ config, lib, pkgs, ... }:
let
  cfg = config.dotfiles;

  dotfilesSetupShell = pkgs.writeShellApplication {
    name = "dotfiles-setup-shell";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.getent
      pkgs.gnugrep
    ];
    text = ''
      add_shell_to_list() {
        local shell_path="$1"
        local shells_file="$2"
        local last_char

        if grep -Fqx "$shell_path" "$shells_file" 2>/dev/null; then
          return 0
        fi

        last_char="$(tail -c 1 "$shells_file" 2>/dev/null || true)"
        if [ -n "$last_char" ]; then
          printf '\n' >> "$shells_file"
        fi
        printf '%s\n' "$shell_path" >> "$shells_file"
        echo "dotfiles: added $shell_path to $shells_file"
      }

      setup_shell() {
        local requested_shell="$1"
        local default_user default_home shells_file target_user target_home
        local shell_name shell_path chsh_bin candidate

        default_user=${lib.escapeShellArg cfg.username}
        default_home=${lib.escapeShellArg cfg.homeDirectory}

        case "$requested_shell" in
          fish | bash | pwsh) ;;
          "")
            echo "dotfiles: setup-shell requires a shell name: fish, bash, or pwsh."
            exit 1
            ;;
          *)
            echo "dotfiles: unsupported shell '$requested_shell'. Supported: fish, bash, pwsh."
            exit 1
            ;;
        esac

        if [ "$(id -u)" -ne 0 ]; then
          echo "dotfiles: setup-shell must be run with sudo (it edits /etc/shells and"
          echo "dotfiles: changes another account's login shell). Try:"
          echo "  sudo $default_home/.nix-profile/bin/dotfiles-setup-shell $requested_shell"
          exit 1
        fi

        target_user="''${DOTFILES_USER:-$default_user}"
        if [ -z "$target_user" ]; then
          echo "dotfiles: could not determine the target user. Set DOTFILES_USER and retry."
          exit 1
        fi

        target_home="''${DOTFILES_HOME:-$default_home}"
        if [ -z "$target_home" ] && command -v getent >/dev/null 2>&1; then
          target_home="$(getent passwd "$target_user" | cut -d: -f6)" || true
        fi
        if [ -z "$target_home" ]; then
          echo "dotfiles: could not determine the home directory for $target_user."
          echo "dotfiles: set DOTFILES_HOME explicitly and try again."
          exit 1
        fi

        shells_file="''${DOTFILES_SHELLS_FILE:-/etc/shells}"
        [ -e "$shells_file" ] || touch "$shells_file"

        shell_path=""
        for shell_name in fish bash pwsh; do
          candidate="$target_home/.nix-profile/bin/$shell_name"
          if [ -x "$candidate" ]; then
            add_shell_to_list "$candidate" "$shells_file"
            if [ "$shell_name" = "$requested_shell" ]; then
              shell_path="$candidate"
            fi
          fi
        done

        if [ -z "$shell_path" ]; then
          echo "dotfiles: $requested_shell was not found in $target_user's nix profile"
          echo "dotfiles: ($target_home/.nix-profile/bin/$requested_shell)."
          echo "dotfiles: activate Home Manager first (e.g. home-manager switch --flake github:TheFurnace/dotfiles)."
          exit 1
        fi

        chsh_bin="''${DOTFILES_CHSH:-$(command -v chsh 2>/dev/null || true)}"
        if [ -z "$chsh_bin" ]; then
          echo "dotfiles: added shells to $shells_file, but 'chsh' is not available."
          echo "dotfiles: use your distro's preferred shell-change command to set:"
          echo "  $shell_path"
          exit 1
        fi

        if "$chsh_bin" -s "$shell_path" "$target_user"; then
          echo "dotfiles: login shell for $target_user set to $shell_path"
        else
          echo "dotfiles: failed to set $target_user's login shell to $shell_path."
          exit 1
        fi
      }

      setup_shell "''${1:-}"
    '';
  };
in
{
  config = lib.mkIf cfg.enable {
    home.packages = [ dotfilesSetupShell ];
  };
}
