# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A personal NixOS + Home Manager flake configuration for two machines: `laptop` (physical, GNOME) and `wsl` (NixOS-WSL). Everything is Nix — there is no build system, test suite, or linter. "Testing a change" means evaluating/building the configuration.

## Commands

```bash
# Apply the configuration to the current machine (alias: `rebuild`)
sudo nixos-rebuild switch --flake ~/.nixos-config#$(hostname) --impure

# Build without activating — the fastest way to verify a change compiles
nixos-rebuild build --flake ~/.nixos-config#laptop --impure
nixos-rebuild build --flake ~/.nixos-config#wsl --impure

# Evaluate only (catches syntax/attribute errors without building derivations)
nix eval ~/.nixos-config#nixosConfigurations.laptop.config.system.build.toplevel --impure

# Update inputs
nix flake update            # all inputs
nix flake lock --update-input nixpkgs

# Dev shells (alias: `shell <name>`, no args lists them)
nix develop ~/.nixos-config#web

# Garbage collect (alias: `clean`)
sudo nix-collect-garbage -d && sudo nix-store --optimize
```

`--impure` is mandatory: `modules/core/networking.nix` reads `/home/progme/.nixos-secrets.nix` by absolute path and `throw`s if it is missing. The flake output names (`laptop`, `wsl`) intentionally match `networking.hostName` so the `$(hostname)` rebuild alias works.

Note that Home Manager is wired in as a NixOS module (`home-manager.users.progme`), so there is no separate `home-manager switch` — a `nixos-rebuild switch` applies user config too.

## Architecture

The critical distinction is **which option namespace a file belongs to**, because the import trees are separate and placing a file in the wrong one is an evaluation error:

| Tree | Namespace | Entry point |
|---|---|---|
| `modules/core/`, `modules/desktop/`, `modules/services/` | NixOS system options (`services.*`, `boot.*`, `users.*`) | `hosts/<host>/configuration.nix` |
| `modules/programs/{cli,apps,dev}/`, `hosts/laptop/gnome/` | Home Manager options (`programs.*`, `home.packages`, `dconf.settings`) | `hosts/<host>/home.nix` |

### Auto-import

`modules/lib/auto-import.nix` is a recursive directory scanner used by every `default.nix` in `modules/`. It returns every `*.nix` file in a directory (excluding `default.nix`) plus any subdirectory that has its own `default.nix` (recursing into those that don't).

Consequence: **dropping a `.nix` file into an auto-imported directory activates it immediately** — no import line to add anywhere. Conversely, there is no way to disable a module except deleting it or filtering the import list, which is exactly what `hosts/wsl/home.nix` does to exclude `modules/programs/cli/rclone.nix`:

```nix
cliModules = builtins.filter
  (path: builtins.baseNameOf (toString path) != "rclone.nix")
  (import ../../modules/lib/auto-import.nix ../../modules/programs/cli);
```

If a module should apply to only one host, put it under `hosts/<host>/` instead — files directly under `hosts/` are imported by explicit path, not scanned.

### Host divergence

- `hosts/laptop/configuration.nix` imports all of `modules/core` and `modules/services` wholesale, plus the desktop modules.
- `hosts/wsl/configuration.nix` deliberately cherry-picks individual core files (`users.nix`, `locale.nix`, `nix.nix`) to avoid pulling in bootloader, networking/WiFi, and font configuration that don't apply under WSL.

So a new file added to `modules/core/` reaches the laptop automatically but **not** WSL — add it to the WSL import list explicitly if needed.

Every file under `hosts/` is currently reached by an import chain. A file dropped directly under `hosts/<host>/` is **not** scanned — it has to be listed in that host's `configuration.nix` or `home.nix` to do anything.

### Conventions

- One program per file, named after the program; the file carries both the package and its full config.
- Prefer the Home Manager `programs.<name>` module over bare `home.packages` when one exists.
- Comments explain *why*, above each option block — match that density.
- `system.stateVersion` / `home.stateVersion` are `26.05`; don't bump them.
- Assets (`assets/p10k.zsh`, cursors, wallpapers) are pulled in with `builtins.readFile` or path references from the relevant module, not copied into the store by hand.

### GNOME extensions

Adding one takes two edits: a file in `hosts/laptop/gnome/extensions/` installing `pkgs.gnomeExtensions.<name>` (picked up automatically — that directory has no `default.nix`, so auto-import recurses into it), and its UUID appended to `enabled-extensions` in `hosts/laptop/gnome/extensions/enabled.nix`. Installing the package alone does not enable it.
