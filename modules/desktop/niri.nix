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

  # Polkit authentication agent. niri starts none, and Ambxst has no agent of
  # its own, so in this session a pkexec prompt had nowhere to appear at all —
  # the dialog the laptop shows today is gnome-shell acting as its own agent,
  # which exists only inside the GNOME session.
  #
  # Soteria is GTK 4, and Ambxst's theme generator writes
  # ~/.config/gtk-4.0/gtk.css from the active palette, so the dialog picks up
  # the Windows 11 colours with nothing further to wire. A Qt agent would have
  # needed qt6ct and QT_QPA_PLATFORMTHEME on top, because the Qt side of that
  # generator only writes a colour scheme file.
  security.soteria.enable = true;

  # The module binds its unit to graphical-session.target, which GNOME reaches
  # as well. polkit allows exactly one agent per session, so there the second
  # registration would fail and Restart=on-failure would retry it every second
  # for the life of the session. Tie it to the compositor instead: WantedBy
  # pulls it in when niri starts, PartOf stops it when niri does.
  systemd.user.services.polkit-soteria = {
    wantedBy = lib.mkForce [ "niri.service" ];
    partOf = [ "niri.service" ];
  };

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
