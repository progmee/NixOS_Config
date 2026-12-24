{ pkgs, ... }:

{
  # Install the Blur My Shell GNOME extension
  home.packages = with pkgs; [
    gnomeExtensions.blur-my-shell
  ];

  # Declarative configuration for Blur My Shell via dconf
  dconf.settings = {
    "org/gnome/shell/extensions/blur-my-shell" = {
      rounded-blur-found = false;

      # Matches CURRENT_SETTINGS_VERSION in the extension. It has to be set:
      # on a lower value the extension runs its migration on first start, which
      # overwrites the per-component sigma/brightness below with the values from
      # the deprecated global keys.
      settings-version = 2;
    };

    # Blur effect settings for application folders
    "org/gnome/shell/extensions/blur-my-shell/appfolder" = {
      brightness = 1.0;
      sigma = 10;
    };

    # Blur settings for regular applications
    "org/gnome/shell/extensions/blur-my-shell/applications" = {
      pipeline = "pipeline_default";
    };

    # Apply the panel blur below to the Dash to Panel panel as well — without
    # this the shell's own top panel is blurred and the actual taskbar is not.
    # The Dash to Dock section that used to live here did nothing: that
    # extension is not installed, Dash to Panel is (see dash-to-panel.nix).
    "org/gnome/shell/extensions/blur-my-shell/dash-to-panel" = {
      blur-original-panel = true;
    };

    # Blur settings for the lock screen
    "org/gnome/shell/extensions/blur-my-shell/lockscreen" = {
      pipeline = "pipeline_default";
    };

    # Blur settings for the GNOME overview screen
    "org/gnome/shell/extensions/blur-my-shell/overview" = {
      pipeline = "pipeline_default";
    };

    # Blur settings for the top GNOME panel
    "org/gnome/shell/extensions/blur-my-shell/panel" = {
      brightness = 0.6;
      corner-radius = 0;
      override-background = false;
      pipeline = "pipeline_default";
      sigma = 30;
    };

    # Blur settings for screenshots
    "org/gnome/shell/extensions/blur-my-shell/screenshot" = {
      pipeline = "pipeline_default";
    };
  };
}