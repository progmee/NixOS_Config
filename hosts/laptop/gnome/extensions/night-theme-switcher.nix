{ pkgs, ... }:

{
  # Install Night Theme Switcher extension package
  home.packages = with pkgs; [
    gnomeExtensions.night-theme-switcher
  ];

  # The extension splits its settings across three schemas, and only
  # `settings-version` lives at the root path — everything below has to go into
  # the matching subpath or it is written into dconf and never read.
  dconf.settings = {
    "org/gnome/shell/extensions/nightthemeswitcher/time" = {
      # Use geolocation/sun schedule instead of a fixed manual timetable
      manual-schedule = false;

      # Global shortcut to trigger theme switching on demand
      nightthemeswitcher-ondemand-keybinding = [ "<Shift><Super>t" ];
    };

    "org/gnome/shell/extensions/nightthemeswitcher/commands" = {
      # Run the commands below on each switch; off by default upstream
      enabled = true;

      # Shell command executed at sunrise (light cursor theme and light shell theme)
      sunrise = ''
        gsettings set org.gnome.desktop.interface cursor-theme 'moga-white'
        dconf write /org/gnome/shell/extensions/user-theme/name "'fluent-gtk-theme-master-Light'"
      '';

      # Shell command executed at sunset (dark cursor theme and dark shell theme)
      sunset = ''
        gsettings set org.gnome.desktop.interface cursor-theme 'moga-dark'
        dconf write /org/gnome/shell/extensions/user-theme/name "'fluent-gtk-theme-master-Dark'"
      '';
    };
  };
}
