# Dotfiles agent context

## Purpose

Personal Linux environment flake supporting:

- Standalone Home Manager on WSL (`homeConfigurations.ferndq` and `homeConfigurations.ferndq-dev`).
- NixOS Home Manager integration (`homeManagerModules.default`, consumed by `TheFurnace/nixos`).

Read `docs/architecture.md` before changing module boundaries. Key rules:

- Nix owns reproducible packages, configuration, and helper scripts.
- Pi and Codex stay outside Nix behind `dotfiles-ai`.
- Git identity and secrets stay out of this repository (`~/.config/git/local`).
- Home Manager activation must remain deterministic and offline-capable.

## Layout

```text
flake.nix               Outputs: homeManagerModules.default, homeConfigurations, checks, devShells, formatter
modules/
  home/                 Reusable Home Manager module (gated by dotfiles.enable)
  checks.nix            Pure Nix verification checks run by `nix flake check`
.config/                Recursively managed XDG configuration assets
.github/workflows/
  ci.yml                Runs `nix flake check`
  flake-update.yml      Scheduled lock update + `nix flake check`
```

## Conventions

- Keep `flake.nix` as composition glue; implementation belongs in `modules/`.
- Gate every Home Manager contribution with `dotfiles.enable` and preserve the `dotfiles.*` option contract consumed by `TheFurnace/nixos`.
- Gate feature-specific configs/packages by `dotfiles.features.{desktop,development,aiTools}.enable`.
- Add non-Fish configuration under `.config/`; `modules/home/config-files.nix` discovers it recursively. Express Fish configuration through `programs.fish`.
- Honor resolved Home Manager paths (`config.xdg.configHome`, `$XDG_CONFIG_HOME`); do not hard-code `~/.config`.

## Validation

```sh
nix flake check
```

Update `modules/checks.nix` whenever changing module options, packages, shell hooks, or managed files so regressions are caught across `wsl`, `laptop-hm`, `mutable`, and `disabled` modes.
