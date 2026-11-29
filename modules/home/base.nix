{ config, lib, osConfig ? null, pkgs, ... }:
let
  cfg = config.dotfiles;
  isStandaloneHomeManager = osConfig == null;
in
{
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !cfg.mutable || (cfg.localPath != "" && lib.hasPrefix "/" cfg.localPath);
        message = "dotfiles.localPath must be an absolute path when dotfiles.mutable = true.";
      }
    ];

    # Allow callers to override these explicitly, while still making the
    # module self-contained by default.
    home.username = lib.mkDefault cfg.username;
    home.homeDirectory = lib.mkDefault cfg.homeDirectory;

    # Helps downstream tools pick fish even outside NixOS.
    home.sessionVariables.SHELL = "${pkgs.fish}/bin/fish";

    # Needed so GUI apps such as kitty can resolve configured fonts.
    fonts.fontconfig.enable = cfg.features.desktop.enable;

    # Keep nix-command and flakes enabled on standalone/WSL hosts without
    # conflicting with a system-managed NixOS configuration or single-user Nix.
    xdg.configFile."nix/nix.conf" = lib.mkIf isStandaloneHomeManager {
      text = lib.mkDefault ''
        experimental-features = nix-command flakes
      '';
    };
  };
}
