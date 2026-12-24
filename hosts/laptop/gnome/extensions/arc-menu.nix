{ lib, pkgs, ... }:

let
  inherit (lib.hm.gvariant)
    mkArray
    mkDictionaryEntry
    mkTuple
    type
    ;

  # `pinned-apps` is aa{ss} — one string→string dictionary per pinned entry.
  # A plain Nix string here would be stored as a GVariant string and silently
  # ignored by ArcMenu, which reads the key with its declared type.
  appEntry = type.dictionaryEntryOf [ type.string type.string ];
  mkApp = attrs: mkArray appEntry (lib.mapAttrsToList (k: v: mkDictionaryEntry [ k v ]) attrs);
in
{
  # Install GNOME extensions
  home.packages = with pkgs; [
    gnomeExtensions.arc-menu
  ];

  # Declarative configuration for the ArcMenu extension via dconf.
  # The schema path is `arcmenu`, not `arc-menu` — the dashed spelling only
  # exists in the nixpkgs attribute name, and writing to it leaves every
  # setting below at its default.
  dconf.settings = {
    "org/gnome/shell/extensions/arcmenu" = {
      force-menu-location = "BottomCentered";
      left-panel-width = 175;
      # Use the NixOS logo as the menu button icon
      menu-button-icon = "resource:///org/gnome/shell/extensions/arcmenu/icons/scalable/actions/distro-nixos.svg";
      menu-button-icon-size = 35;
      menu-height = 750;
      menu-layout = "11";

      pinned-apps = mkArray (type.arrayOf appEntry) [
        (mkApp { id = "org.gnome.Nautilus.desktop"; })
        (mkApp {
          id = "gnome-extensions prefs arcmenu@arcmenu.com";
          name = "ArcMenu Settings";
          icon = "ArcMenu_ArcMenuIcon";
        })
      ];

      # a(ib) — (menu index, visible?) for suspend/log out/restart/… Only the
      # first entry differs from the upstream default: no Lock in the menu.
      power-options = mkArray (type.tupleOf [ type.int32 type.boolean ]) [
        (mkTuple [ 0 false ])
        (mkTuple [ 1 true ])
        (mkTuple [ 2 true ])
        (mkTuple [ 3 true ])
        (mkTuple [ 4 false ])
        (mkTuple [ 5 false ])
        (mkTuple [ 6 false ])
        (mkTuple [ 7 false ])
      ];

      # (bi) — (round the search entry?, radius)
      search-entry-border-radius = mkTuple [ true 25 ];
    };
  };
}
