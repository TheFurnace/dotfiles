# Architecture

## Goal

Maintain one personal Linux environment flake that can be activated directly on any WSL distro (without a second consumer flake) while remaining directly importable as a Home Manager module on NixOS (`TheFurnace/nixos`).

## Boundaries

### Nix owns stable state

This flake owns packages, program options, XDG files, shell integration, and small helper scripts (`dotfiles-setup-shell`, `dotfiles-ai`). Home Manager activation is deterministic and offline-capable.

### Upstream owns fast-moving AI clients

Pi and Codex are intentionally not pinned in the Nix store. Their upstream installers manage their binaries while Nix supplies supporting tools (`tmux`, `jq`, `python3`) and the explicit `dotfiles-ai` CLI.

### Local files own identity and secrets

Git author identities (personal and work) live outside Nix in `~/.config/git/local`, included automatically by `programs.git`.

## Composition

```text
flake.nix
├── homeManagerModules.default   (modules/home/)
│   ├── core shell/editor/git/xdg configuration
│   ├── recursively managed .config assets (feature-gated)
│   ├── optional desktop (kitty + Fira Code) and development packages
│   ├── optional AI helpers (dotfiles-ai, tmux, jq, python3)
│   └── standalone-only nix.conf + home-manager CLI (when osConfig == null)
├── homeConfigurations.ferndq     (WSL immutable, desktop disabled)
├── homeConfigurations.ferndq-dev (WSL mutable -> /home/ferndq/dotfiles)
└── checks.<system>               (wsl, laptop-hm, mutable, disabled)
```

## Invariants

1. Enabling the module never accesses the network during activation.
2. Disabling the module (`dotfiles.enable = false`) contributes no managed files or packages.
3. Optional feature groups (`desktop`, `development`, `aiTools`) gate both packages and their managed config/data files.
4. Standalone-only settings (`programs.home-manager`, `~/.config/nix/nix.conf`) are omitted when embedded in NixOS (`osConfig != null`).
5. Immutable mode never depends on a local checkout; mutable mode requires an absolute `localPath`.
6. `nix flake check` exercises all four modes (`wsl`, `laptop-hm`, `mutable`, `disabled`).
