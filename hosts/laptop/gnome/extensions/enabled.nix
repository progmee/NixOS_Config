{ ... }:

{
  # Enable extensions for gnome
  dconf.settings = {
    "org/gnome/shell" = {
      # nixpkgs pins each extension to the packaged GNOME release, so the
      # per-extension version check only produces false negatives. The key is
      # `disable-extension-version-validation`; `check-extension-version` is not
      # part of org.gnome.shell and was written into dconf unread.
      disable-extension-version-validation = true;

      disable-user-extensions = false;
      enabled-extensions = [
        "user-theme@gnome-shell-extensions.gcampax.github.com"
        "clipboard-indicator@tudmotu.com"
        "dash-to-panel@jderose9.github.com"
        "arcmenu@arcmenu.com"
        "nightthemeswitcher@romainvigier.fr"
        "blur-my-shell@aunetx"
        "date-menu-formatter@marcinjakubowski.github.com"
        "no-overview@fthx"
      ];
    };
  };
}