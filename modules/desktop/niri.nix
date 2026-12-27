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
  # its own, so in this session a pkexec prompt has nowhere to appear at all.
  #
  # hyprpolkitagent is QML on Qt 6 and styles itself through
  # hyprland-qt-support, so unlike the GTK 4 agents its dialog does not read as
  # a stray GNOME window in a session that has no GNOME in it.
  security.polkit.enable = true;

  # The package ships a unit of its own, but it is wanted by
  # graphical-session.target, which GNOME reaches as well. polkit allows
  # exactly one agent per session, so there the second registration would fail
  # and Restart=on-failure would retry it every second for the life of the
  # session. Declare the unit here instead and tie it to the compositor:
  # WantedBy pulls it in when niri starts, PartOf stops it when niri does.
  #
  # The binary sits in libexec rather than bin, so lib.getExe does not apply.
  systemd.user.services.hyprpolkitagent = {
    description = "Polkit authentication agent for the niri session";

    wantedBy = [ "niri.service" ];
    partOf = [ "niri.service" ];
    after = [ "niri.service" ];

    serviceConfig = {
      ExecStart = "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
      Type = "simple";
      Slice = "session.slice";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 5;

      # hyprland-qt-support derives every colour it draws from the Qt palette,
      # and Qt's default theme on a bare Wayland session builds a light one —
      # a white dialog in front of a dark desktop. The portal theme does not
      # fix it: it reports prefer-dark correctly, but Qt never turns that into
      # a palette. qt6ct does, and hosts/laptop/ambxst/qt.nix points it at the
      # colour scheme the shell generates, so the dialog comes out in the
      # Windows 11 tones rather than merely dark.
      #
      # The same two variables are set in the niri config's environment block,
      # and this is not redundant: that block is inherited by what the
      # compositor spawns, while a systemd user service is started by the user
      # manager and inherits nothing from it.
      #
      # QT_PLUGIN_PATH carries the platform theme itself: the package's own
      # wrapper only prefixes the paths of its build inputs, and qt6ct is not
      # one of them.
      Environment = [
        "QT_QPA_PLATFORMTHEME=qt6ct"
        "QT_PLUGIN_PATH=${pkgs.kdePackages.qt6ct}/lib/qt-6/plugins"
      ];
    };
  };

  # No geoclue entry for darkman here any more, deliberately. Being listed was
  # not enough: geoclue only answers a client an authorisation agent has
  # approved, GNOME Shell is what provides that agent, and this session has
  # none — so the request failed and took darkman down with it once a minute.
  # hosts/laptop/ambxst/theme.nix now gives it fixed coordinates instead, and
  # the comment there has the detail.

  # The Ambxst module turns these on with mkDefault and they are all wanted:
  # upower and power-profiles-daemon back its battery and performance widgets,
  # and NetworkManager is already enabled in modules/core/networking.nix.
  #
  # gpu-screen-recorder is the exception worth naming: enabling it installs a
  # setuid gsr-kms-server wrapper. That is the price of the shell's built-in
  # screen recorder; drop the line below to opt out and lose that one feature.
  programs.gpu-screen-recorder.enable = true;
}
