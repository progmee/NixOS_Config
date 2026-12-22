{ config, pkgs, ... }:

{
  # Enable and configure Claude Code CLI via Home Manager
  programs.claude-code = {
    enable = true;

    # Optional: pass settings directly to ~/.claude/settings.json
    settings = {
      # theme = "dark";
    };
  };
}