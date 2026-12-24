{ config, pkgs, ... }:

{
  # Shell aliases configuration for Zsh
  programs.zsh.shellAliases = {
    # Zoxide replacement for standard cd
    cd = "z";

    # Git interface alias
    lg = "lazygit";

    # System monitoring aliases
    htop = "btop";
    top = "btop";

    # Editor shortcuts and root privileges environment preservation.
    # Micro is the editor this config installs (see cli/micro.nix); the former
    # nvim targets were left behind when Neovim was dropped from the profile.
    v = "micro";
    vi = "micro";
    vim = "micro";
    sv = "sudo -E micro";

    # Fastfetch custom layout configuration
    fetch = "fastfetch --logo none --structure OS:Kernel:Uptime:Packages:Shell:Display:CPU:GPU:Memory:Disk:Break";

    # Batman (bat-powered man pages) integration alias
    man = "batman";

    # Bat (cat replacement) formatting configurations
    cat = "bat --style=plain --pager=never";
    preview = "bat --style=numbers,changes,header";

    # Claude Code without permission prompts, reuses the claude() wrapper below
    claude-bypass = "claude --dangerously-skip-permissions";

    # Eza (modern ls replacement) aliases with icons and formatting
    ls = "eza --icons=always";
    l  = "eza -lbF --git --icons=always";
    ll = "eza -lbghmuF --git --icons=always";
    lt = "eza --tree --level=2 --icons=always";
    tree = "eza --tree --icons=always";

    # Ripgrep search replacement for grep
    grep = "rg";

    # System maintenance and update shortcuts
    rebuild = "sudo nixos-rebuild switch --flake ~/.nixos-config#$(hostname) --impure";
    clean = "clear && sudo nix-collect-garbage -d && sudo nix-store --optimize";
  };

  # Custom shell functions — an alias cannot skip the mcp flags conditionally
  programs.zsh.initContent = ''
    # Claude Code mcp server tools disabling, only when a project config exists
    claude() {
      if [ -f .mcp.json ]; then
        command claude --strict-mcp-config --mcp-config .mcp.json "$@"
      else
        command claude "$@"
      fi
    }

    shell() {
      if [ "$1" ]; then
        nix develop "$HOME/.nixos-config#$1"
      else
        echo "Available devShells:"
        nix eval --raw "$HOME/.nixos-config#devShells.x86_64-linux" --apply 'attrs: builtins.concatStringsSep "\n" (builtins.attrNames attrs)' 2>/dev/null
        echo ""
      fi
    }
  '';
}