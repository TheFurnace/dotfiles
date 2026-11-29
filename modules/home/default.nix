{ self, nix-index-database }:
{ ... }:
{
  imports = [
    ./options.nix
    ./base.nix
    ./xdg.nix
    ./packages.nix
    (import ./programs.nix { inherit nix-index-database; })
    ./ai-tools.nix
    ./gh.nix
    ./fish
    (import ./config-files.nix { inherit self; })
    ./data-files.nix
    ./setup-shell.nix
    ./activation.nix
  ];
}
