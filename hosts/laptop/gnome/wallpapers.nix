{ config, pkgs, ... }:

let
  # Wallpaper sources inside the flake
  wallpapersRoot = ../../../assets/wallpapers;

  # ...and where they are materialized in $HOME. Pointing dconf straight at the
  # flake source (`toString ../../../assets/wallpapers`) stores a plain string
  # with no store context, so the `/nix/store/...-source` copy is not a
  # dependency of any generation: `nix-collect-garbage -d` deletes it and the
  # desktop goes black until the next rebuild. Linking the directory through
  # xdg.dataFile makes it a real dependency of the Home Manager generation and
  # gives a stable path that survives garbage collection.
  wallpapersDir = "${config.xdg.dataHome}/wallpapers";

  # Explicitly list your wallpaper themes/folders here for 100% stability.
  wallpaperDirs = [ "mountains" ]; # Add new folder names here as you create them (e.g. [ "mountains" "road" ])

  # Each theme folder holds a light/dark pair; either variant may be .jpg or .png
  extOf = folderName: variant:
    if builtins.pathExists (wallpapersRoot + "/${folderName}/${variant}.png")
    then "png"
    else "jpg";

  fileOf = folderName: variant:
    "${wallpapersDir}/${folderName}/${variant}.${extOf folderName variant}";

  # Generate paired XML entries safely per directory
  wallpaperEntries = pkgs.lib.concatMapStringsSep "\n" (folderName: ''
    <wallpaper deleted="false">
      <name>${pkgs.lib.toUpper (builtins.substring 0 1 folderName)}${builtins.substring 1 999 folderName}</name>
      <filename>${fileOf folderName "light"}</filename>
      <filename-dark>${fileOf folderName "dark"}</filename-dark>
      <options>zoom</options>
      <shade_type>solid</shade_type>
      <pcolor>#ffffff</pcolor>
      <scolor>#000000</scolor>
    </wallpaper>
  '') wallpaperDirs;
in
{
  # Keep the image files reachable under a GC-safe path in $HOME
  xdg.dataFile."wallpapers".source = "${wallpapersRoot}";

  # Generate safe and clean XML configuration
  xdg.dataFile."gnome-background-properties/auto-wallpapers.xml".text = ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">
    <wallpapers>
      ${wallpaperEntries}
    </wallpapers>
  '';

  # Set default wallpapers
  dconf.settings = {
    "org/gnome/desktop/background" = {
      picture-uri = "file://${fileOf "mountains" "light"}";
      picture-uri-dark = "file://${fileOf "mountains" "dark"}";
    };
  };
}
