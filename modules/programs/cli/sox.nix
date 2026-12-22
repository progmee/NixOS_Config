{ config, pkgs, ... }:

let
  # SoX probes ALSA first for `-d`/`rec`, which has no usable device under WSLg
  # and blocks instead of failing. An exported AUDIODRIVER fixes that only for
  # login shells, so bake the driver into the binaries: tools that spawn `rec`
  # (Claude Code's /voice probe among them) may run with a plainer environment.
  # PulseAudio is the right backend on both hosts — WSLg exposes a server, and
  # the laptop gets one from pipewire-pulse (modules/desktop/sound.nix).
  #
  # `rec` and `play` are symlinks to the same binary and SoX picks its mode from
  # the name it was called as, so each wrapper has to exec the binary directly
  # with the right --argv0. Wrapping the symlinks in place instead would chain
  # rec -> the sox wrapper, which resets argv[0] and turns `rec` back into plain
  # `sox`. --set-default leaves a manually exported AUDIODRIVER in charge.
  sox-pulseaudio = pkgs.symlinkJoin {
    name = "sox-pulseaudio";
    paths = [ pkgs.sox ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for bin in sox rec play; do
        rm $out/bin/$bin
        makeWrapper ${pkgs.sox}/bin/sox $out/bin/$bin \
          --argv0 $bin \
          --set-default AUDIODRIVER pulseaudio
      done
    '';
  };
in
{
  # Provides the `rec`/`play`/`sox` recorders Claude Code's /voice mode looks
  # for. There is no Home Manager module for SoX, and the nixpkgs build already
  # ships the PulseAudio driver (no Debian-style libsox-fmt-pulse to add), so
  # only the driver default needs fixing up.
  home.packages = [ sox-pulseaudio ];
}
