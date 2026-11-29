{ pkgs, home-manager, homeModule, mkWslHome }:
let
  system = pkgs.stdenv.hostPlatform.system;

  wslPkg = (mkWslHome { inherit system; }).activationPackage;

  mutablePkg = (mkWslHome {
    inherit system;
    mutable = true;
    extraModules = [ { manual.manpages.enable = false; } ];
  }).activationPackage;

  # Simulates TheFurnace/nixos embedding homeManagerModules.default with
  # osConfig present and desktop enabled by default.
  laptopHmPkg = (home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    extraSpecialArgs = { osConfig = { }; };
    modules = [
      homeModule
      {
        dotfiles = {
          enable = true;
          username = "ferndq";
          homeDirectory = "/home/ferndq";
        };
        home.stateVersion = "25.11";
        manual.manpages.enable = false;
      }
    ];
  }).activationPackage;

  disabledPkg = (home-manager.lib.homeManagerConfiguration {
    inherit pkgs;
    modules = [
      homeModule
      {
        dotfiles = {
          enable = false;
          username = "ferndq";
          homeDirectory = "/home/ferndq";
        };
        home.username = "ferndq";
        home.homeDirectory = "/home/ferndq";
        home.stateVersion = "25.11";
        manual.manpages.enable = false;
      }
    ];
  }).activationPackage;

  helpers = ''
    fail() {
      printf 'FAIL: %s\n' "$*" >&2
      exit 1
    }
    assert_exists() {
      [ -e "$1" ] || [ -L "$1" ] || fail "expected path to exist: $1"
    }
    assert_absent() {
      [ ! -e "$1" ] && [ ! -L "$1" ] || fail "expected path to be absent: $1"
    }
    assert_contains() {
      grep -Fq -- "$2" "$1" || fail "expected $1 to contain: $2"
    }
  '';
in
{
  wsl = pkgs.runCommand "check-wsl" { } ''
    ${helpers}
    pkg="${wslPkg}"

    for bin in \
      bash fish nvim git rg gh pwsh direnv zoxide \
      oh-my-posh nix-your-shell tmux jq comma , \
      dotfiles-ai dotfiles-setup-shell home-manager
    do
      assert_exists "$pkg/home-path/bin/$bin"
    done

    # Desktop packages and configs must stay disabled on WSL.
    assert_absent "$pkg/home-path/bin/kitty"
    assert_absent "$pkg/home-files/.config/kitty"

    # Managed configs and local git identity include.
    assert_exists "$pkg/home-files/.config/nvim/init.lua"
    assert_exists "$pkg/home-files/.config/oh-my-posh/themes/lambda.omp.json"
    assert_exists "$pkg/home-files/.config/powershell/Microsoft.PowerShell_profile.ps1"
    assert_exists "$pkg/home-files/.local/share/powershell/Modules/git-completion"

    assert_contains "$pkg/home-files/.config/git/config" "/home/ferndq/.config/git/local"
    assert_contains "$pkg/home-files/.config/git/config" "auth git-credential"
    assert_contains "$pkg/home-files/.config/nix/nix.conf" "experimental-features = nix-command flakes"

    # Shell hooks (prompt, nix-your-shell, OSC 9;9).
    assert_contains "$pkg/home-files/.config/fish/config.fish" "oh-my-posh init fish"
    assert_contains "$pkg/home-files/.config/fish/config.fish" "nix-your-shell fish"
    assert_contains "$pkg/home-files/.config/fish/config.fish" "__update_cwd_osc"
    assert_contains "$pkg/home-files/.bashrc" "oh-my-posh init bash"
    assert_contains "$pkg/home-files/.bashrc" "nix-your-shell bash"
    assert_contains "$pkg/home-files/.bashrc" "__update_cwd_osc"

    # Helper CLI smoke checks.
    if err_output=$("$pkg/home-path/bin/dotfiles-setup-shell" zsh 2>&1); then
      fail "dotfiles-setup-shell unexpectedly accepted zsh"
    fi
    printf '%s\n' "$err_output" | grep -Fq "unsupported shell 'zsh'" || fail "unexpected setup-shell error: $err_output"

    "$pkg/home-path/bin/dotfiles-ai" status >/dev/null

    touch "$out"
  '';

  laptop-hm = pkgs.runCommand "check-laptop-hm" { } ''
    ${helpers}
    pkg="${laptopHmPkg}"

    assert_exists "$pkg/home-path/bin/kitty"
    assert_exists "$pkg/home-files/.config/kitty/kitty.conf"
    assert_exists "$pkg/home-files/.config/nvim/init.lua"
    assert_contains "$pkg/home-files/.config/git/config" "/home/ferndq/.config/git/local"

    # Standalone-only files/tools must not be injected when embedded in NixOS.
    assert_absent "$pkg/home-files/.config/nix/nix.conf"
    assert_absent "$pkg/home-path/bin/home-manager"

    touch "$out"
  '';

  mutable = pkgs.runCommand "check-mutable" { } ''
    ${helpers}
    pkg="${mutablePkg}"

    link="$pkg/home-files/.config/nvim/init.lua"
    assert_exists "$link"
    target="$(readlink "$link")"
    if [ -L "$target" ]; then
      target="$(readlink "$target")"
    fi
    [ "$target" = "/home/ferndq/dotfiles/.config/nvim/init.lua" ] ||
      fail "expected mutable symlink to /home/ferndq/dotfiles/.config/nvim/init.lua, got: $target"

    touch "$out"
  '';

  disabled = pkgs.runCommand "check-disabled" { } ''
    ${helpers}
    pkg="${disabledPkg}"

    assert_absent "$pkg/home-files/.config/git/config"
    assert_absent "$pkg/home-files/.config/nvim/init.lua"
    assert_absent "$pkg/home-files/.config/nix/nix.conf"
    assert_absent "$pkg/home-path/bin/dotfiles-ai"
    assert_absent "$pkg/home-path/bin/dotfiles-setup-shell"

    touch "$out"
  '';
}
