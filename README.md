# NixOS Configuration

![Screenshot of desktop with console](assets/preview/desktop-with-console.png)

Personal NixOS and Home Manager configurations structured for modularity, reproducibility, and clean management across multiple machines.

Home Manager is wired in as a NixOS module (`home-manager.users.progme`), so a single `nixos-rebuild switch` applies both the system and the user configuration — there is no separate `home-manager switch` step.

## Hosts

| Flake output | Machine | Notes |
|---|---|---|
| `laptop` | Physical machine | GNOME desktop, PipeWire, NetworkManager, imports `modules/core` and `modules/services` wholesale |
| `wsl` | NixOS-WSL | Cherry-picks individual modules; no bootloader, fonts, or WiFi configuration |

The output names intentionally match `networking.hostName`, which is what makes the `rebuild` alias work from either machine.

## Project Structure

```text
~/.nixos-config/
├── assets
│   ├── cursors
│   │   ├── moga-dark
│   │   └── moga-white
│   ├── preview
│   ├── wallpapers
│   │   └── mountains
│   └── p10k.zsh
├── hosts
│   ├── laptop
│   │   ├── gnome
│   │   │   └── extensions
│   │   ├── configuration.nix
│   │   ├── hardware-configuration.nix
│   │   └── home.nix
│   └── wsl
│       ├── configuration.nix
│       └── home.nix
├── modules
│   ├── core
│   ├── desktop
│   ├── lib
│   ├── programs
│   │   ├── apps
│   │   ├── cli
│   │   │   └── zsh
│   │   └── dev
│   ├── services
│   └── shells
└── flake.nix
```

## Directory Overview

- **`hosts/`**: Machine-specific configurations. `configuration.nix` is the NixOS entry point and `home.nix` the Home Manager one. Files placed here are imported by explicit path, so this is where host-only modules belong.
- **`modules/`**: Reusable configuration blocks divided by domain:
  - **`core/`**: Base system settings — bootloader, users, localization, fonts, Nix daemon policy, and networking (including the WiFi profile that reads the secrets file).
  - **`desktop/`**: Desktop environment and the sound stack (GNOME, PipeWire with PulseAudio emulation).
  - **`services/`**: System services — `nix-ld`, OpenSSH, Samba, and client-side PulseAudio for hosts without their own sound server.
  - **`programs/`**: User software, categorized into graphical applications (`apps`), command-line tools (`cli`, with Zsh and its aliases under `cli/zsh`), and development toolchains (`dev`).
  - **`shells/`**: Project `devShells` exposed as flake outputs.
  - **`lib/`**: Shared logic — currently the recursive `auto-import.nix` scanner.
- **`assets/`**: Static resources including the Powerlevel10k theme, cursor packs (`moga-dark`, `moga-white`), wallpapers, and README previews.

### Option namespaces

The two import trees are separate, and placing a file in the wrong one is an evaluation error:

| Tree | Namespace |
|---|---|
| `modules/core/`, `modules/desktop/`, `modules/services/` | NixOS system options (`services.*`, `boot.*`, `users.*`) |
| `modules/programs/{cli,apps,dev}/`, `hosts/laptop/gnome/` | Home Manager options (`programs.*`, `home.packages`, `dconf.settings`) |

### Auto-import

Every `default.nix` under `modules/` uses `modules/lib/auto-import.nix`, which returns all `*.nix` files in a directory (except `default.nix`) plus any subdirectory with its own `default.nix`.

In practice: **dropping a `.nix` file into an auto-imported directory activates it immediately** — there is no import line to add. Conversely, the only way to exclude one is to filter the import list, which is what `hosts/wsl/home.nix` does for `rclone.nix`.

Note that a new file in `modules/core/` or `modules/services/` reaches the laptop automatically, but **not** WSL — `hosts/wsl/configuration.nix` lists its imports individually and has to be updated by hand.

## Usage

```bash
# Apply the configuration to the current machine (alias: `rebuild`)
sudo nixos-rebuild switch --flake ~/.nixos-config#$(hostname) --impure

# Build without activating — the fastest way to verify a change compiles
nixos-rebuild build --flake ~/.nixos-config#laptop --impure
nixos-rebuild build --flake ~/.nixos-config#wsl --impure

# Evaluate only, catching syntax and attribute errors without building
nix eval ~/.nixos-config#nixosConfigurations.laptop.config.system.build.toplevel --impure

# Update flake inputs
nix flake update                        # all inputs
nix flake lock --update-input nixpkgs   # just one

# Enter a devShell (alias: `shell <name>`, no args lists them)
nix develop ~/.nixos-config#web

# Garbage collect (alias: `clean`)
sudo nix-collect-garbage -d && sudo nix-store --optimize
```

`--impure` is mandatory: `modules/core/networking.nix` reads the secrets file below by absolute path.

New files must be at least `git add`ed before a rebuild sees them — flakes only read what Git tracks.

### Adding things

- **A program**: one file per program under `modules/programs/{cli,apps,dev}/`, named after it, carrying both the package and its full configuration. Prefer the Home Manager `programs.<name>` module over bare `home.packages` when one exists.
- **A GNOME extension**: two edits — a file in `hosts/laptop/gnome/extensions/` installing `pkgs.gnomeExtensions.<name>`, and its UUID appended to `enabled-extensions` in `extensions/enabled.nix`. Installing the package alone does not enable it.
- **A wallpaper theme**: a folder under `assets/wallpapers/` holding a `light` and `dark` image pair (`.jpg` or `.png`), with the folder name added to `wallpaperDirs` in `hosts/laptop/gnome/wallpapers.nix`.

## Prerequisites & Secrets

This configuration relies on an external local secrets file located outside the repository to keep credentials secure.

Create a file named `.nixos-secrets.nix` in your home directory (`/home/YOUR_USERNAME/.nixos-secrets.nix`):

```nix
{
  home-wifi-password = "your_actual_password";
}
```

`modules/core/networking.nix` imports it and `throw`s a readable error if it is missing. Only the `laptop` host pulls that module in, so WSL builds without the file.

## License

See [LICENSE](LICENSE).
