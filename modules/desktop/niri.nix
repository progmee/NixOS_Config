{ config, lib, pkgs, inputs, ... }:

{
  # Ambxst publishes only a NixOS module (programs.ambxst.enable/.package/
  # .fonts.enable); there is no Home Manager module, so the shell's own
  # configuration is written from hosts/laptop/ambxst instead. Importing the
  # input's module here rather than from flake.nix keeps the session in one
  # file — it is reached only through hosts/laptop/configuration.nix, so WSL
  # never sees it.
  imports = [ inputs.ambxst.nixosModules.default ];

  # Scrollable-tiling Wayland compositor. This is additive: GDM still offers
  # the GNOME session from modules/desktop/gnome.nix, and the greeter lists
  # both, so the whole thing is reverted by picking GNOME at login.
  programs.niri.enable = true;

  # Nautilus is already installed by the GNOME session, and niri ships a
  # portal configuration that prefers the GNOME portal — wiring it as the file
  # chooser means GTK apps get a real dialog under niri too
  programs.niri.useNautilus = true;

  # darkman replaces what night-theme-switcher does under GNOME — it runs the
  # light/dark scripts in hosts/laptop/ambxst at sunrise and sunset. geoclue
  # denies clients it has no entry for, so without this it silently falls back
  # to the fixed coordinates configured alongside those scripts.
  services.geoclue2.appConfig.darkman = {
    isAllowed = true;
    isSystem = false;
  };

  # The Ambxst module turns these on with mkDefault and they are all wanted:
  # upower and power-profiles-daemon back its battery and performance widgets,
  # and NetworkManager is already enabled in modules/core/networking.nix.
  #
  # gpu-screen-recorder is the exception worth naming: enabling it installs a
  # setuid gsr-kms-server wrapper. That is the price of the shell's built-in
  # screen recorder; drop the line below to opt out and lose that one feature.
  programs.gpu-screen-recorder.enable = true;
}
