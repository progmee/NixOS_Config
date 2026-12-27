{ pkgs, ... }:

{
  # Ghostty terminal settings and keybindings. The module installs the package
  # itself, so there is no home.packages entry here.
  programs.ghostty = {
    enable = true;
    
    settings = {      
      # Set the font family (make sure the font is installed on your system)
      font-family = "JetBrainsMono Nerd Font";
      font-size = 12;
      
      # Window decorations (true for native title bar/borders, false for borderless)
      window-decoration = true;
      
      # Fully opaque: under the Ambxst session the wallpaper and the shell's
      # own halftone surfaces show through a translucent terminal and make the
      # text hard to read, so the background stays a flat colour
      background-opacity = 1.0;

      # Ghostty draws the grid flush against the window edge by default, which
      # puts the first column directly on the border. Equal padding on both
      # axes, and window-padding-balance so the leftover space from a window
      # size that is not a whole number of cells is split between the two
      # sides instead of being added to one of them.
      window-padding-x = 8;
      window-padding-y = 8;
      window-padding-balance = true;

      # Automatic theme switching using built-in themes
      theme = "dark:Adwaita Dark,light:Adwaita";
    };
  };
}