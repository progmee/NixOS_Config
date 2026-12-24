{ config, pkgs, ... }:

{
  # wl-copy, for the Ctrl+Y binding below. Both hosts run Wayland (GNOME on the
  # laptop, WSLg on wsl), and without this the binding fails silently
  home.packages = [ pkgs.wl-clipboard ];

  # Enable and configure fzf (interactive fuzzy finder)
  programs.fzf = {
    enable = true;
    enableZshIntegration = true; # Automatically enables Ctrl+R, Ctrl+T, and Alt+C keybindings in Zsh
    
    # Visual and interactive customization options
    defaultOptions = [
      "--height 100%"
      "--border"
      "--reverse"
      
      # 1. File preview using bat (with syntax highlighting)
      "--preview 'bat --style=numbers --color=always --line-range :300 {}'"
      "--preview-window 'right:60%'"
      
      # 2. Open the selected file in micro on Ctrl+O and exit fzf
      "--bind 'ctrl-o:execute(micro {})+abort'"
      
      # 3. Copy file path to the Wayland clipboard on Ctrl+Y
      "--bind 'ctrl-y:execute-silent(echo -n {} | wl-copy)+abort'"
    ];
  };
}