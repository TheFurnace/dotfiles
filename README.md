# dotfiles

Personal Linux environment built with Nix and Home Manager, supporting:

- **WSL (standalone Home Manager)** — directly activatable from this flake without a separate consumer flake.
- **NixOS** — exports `homeManagerModules.default` for consumption by [`TheFurnace/nixos`](https://github.com/TheFurnace/nixos).

Two deliberate layers:

- **Nix core** — reproducible packages, shell configuration, editor settings, terminal configuration, and helper scripts.
- **Edge tools** — Pi and Codex stay outside Nix behind an explicit `dotfiles-ai` helper so they can follow upstream releases independently of `flake.lock`.

## Quick start on a fresh WSL distro

With Nix installed:

```sh
# First activation (before flakes are enabled in nix.conf):
nix --extra-experimental-features "nix-command flakes" \
  run home-manager -- switch -b backup --flake github:TheFurnace/dotfiles

# Optional, once per distro to set Fish as the login shell:
sudo ~/.nix-profile/bin/dotfiles-setup-shell fish
```

Standalone activation writes `~/.config/nix/nix.conf` with `experimental-features = nix-command flakes` and installs `home-manager`, so subsequent updates are simply:

```sh
home-manager switch --flake github:TheFurnace/dotfiles
# or from a local clone at ~/dotfiles:
home-manager switch --flake ~/dotfiles
```

## Mutable development mode (Neovim / config tinkering)

Switch to `ferndq-dev` to replace managed `.config/` files with live out-of-store symlinks into `~/dotfiles/.config`:

```sh
home-manager switch --flake ~/dotfiles#ferndq-dev
```

Edits to existing files take effect immediately without rebuilding. Adding or removing files still requires a rebuild so the symlink set updates. Switch back to immutable mode anytime with:

```sh
home-manager switch --flake ~/dotfiles
```

## Git identities

`programs.git` includes `~/.config/git/local` (untracked) so personal and work identities stay out of this repository without modifying `~/.gitconfig` (which would shadow managed `gh` credential helpers).

For a single-purpose WSL distro:

```ini
# ~/.config/git/local
[user]
  name = Fernando D Quintero
  email = you@example.com
```

For a machine that mixes multiple identities (personal + work), use `includeIf`:

```ini
# ~/.config/git/local
[user]
  name = Fernando D Quintero
  email = personal@example.com

[includeIf "gitdir:~/dev/work/"]
  path = ~/.config/git/work
```

## Managing Pi and Codex

Home Manager installs stable runtime dependencies (`tmux`, `jq`, `python3`) and `dotfiles-ai`, without performing network installs during activation:

```sh
dotfiles-ai status
dotfiles-ai install all
dotfiles-ai update all
dotfiles-ai update pi
dotfiles-ai update codex
```

## Use from NixOS

Import `homeManagerModules.default` inside your NixOS Home Manager user module:

```nix
{
  imports = [ dotfiles.homeManagerModules.default ];

  dotfiles = {
    enable = true;
    username = "ferndq";
    homeDirectory = "/home/ferndq";
    # Optional for live config editing:
    # mutable = true;
    # localPath = "/home/ferndq/Repos/dotfiles";
  };
}
```

`features.desktop.enable` defaults to `true` (so NixOS gets Kitty, Fira Code, and fontconfig) and is disabled on the standalone WSL `ferndq` / `ferndq-dev` targets.

## Outputs

| Output | Purpose |
|---|---|
| `homeConfigurations.ferndq` | Standalone WSL configuration (`x86_64-linux`, `genericLinux`, headless) |
| `homeConfigurations.ferndq-dev` | Same as `ferndq` with `mutable = true` linked to `/home/ferndq/dotfiles` |
| `homeManagerModules.default` | Reusable Home Manager module (consumed by `TheFurnace/nixos`) |
| `checks.<system>.*` | `wsl`, `laptop-hm`, `mutable`, and `disabled` verification checks |
| `devShells.<system>.default` | Nix dev shell (`nixd`, `alejandra`) |
| `formatter.<system>` | `alejandra` |

## Validation

```sh
nix flake check
```

See [docs/architecture.md](docs/architecture.md) for design boundaries and invariants.
