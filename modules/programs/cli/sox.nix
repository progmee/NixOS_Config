{ config, pkgs, ... }:

{
  # SoX provides the `rec`/`play`/`sox` recorders Claude Code's /voice mode
  # looks for. There is no Home Manager module for it, and the nixpkgs build
  # already ships the PulseAudio driver (no Debian-style libsox-fmt-pulse
  # package to add), so the plain package is enough.
  home.packages = [ pkgs.sox ];

  home.sessionVariables = {
    # Without this SoX probes ALSA first for `-d`/`rec`, which has no usable
    # device under WSLg and blocks instead of failing. PulseAudio is the right
    # backend on both hosts: WSLg exposes one, and the laptop gets one from
    # pipewire-pulse (modules/desktop/sound.nix).
    AUDIODRIVER = "pulseaudio";
  };
}
