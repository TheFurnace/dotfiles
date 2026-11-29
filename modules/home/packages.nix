{ config, lib, pkgs, ... }:
let
  cfg = config.dotfiles;
in
{
  config = lib.mkIf cfg.enable {
    # Keep standalone package installation centralized here. Tools managed by
    # dedicated Home Manager program modules (git, gh, neovim, fish, etc.) are
    # installed by those modules instead of being duplicated here.
    home.packages = with pkgs; [
      ripgrep
      nix-your-shell
      oh-my-posh
    ] ++ lib.optionals cfg.features.development.enable [
      clang
      powershell
      tree-sitter
      roslyn-ls
      python3
    ] ++ lib.optionals cfg.features.desktop.enable [
      fira-code
      kitty
    ];
  };
}
