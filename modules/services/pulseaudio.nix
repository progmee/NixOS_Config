{ config, lib, pkgs, ... }:

{
  # Client-side PulseAudio wiring for hosts that have no sound server of their
  # own. WSLg already runs the PulseAudio daemon on the Windows side and
  # publishes it as a socket, so only the client needs configuring.
  #
  # Guarded on PipeWire so the module stays inert on the laptop, where
  # modules/desktop/sound.nix provides the PulseAudio socket through
  # pipewire-pulse and a second server would conflict with it.
  config = lib.mkIf (!config.services.pipewire.enable) {
    # Never start a local daemon: it would find no devices and fight WSLg
    # for the socket below
    services.pulseaudio.enable = false;

    # pactl/pacat, for listing sources and testing the server by hand
    environment.systemPackages = [ pkgs.pulseaudio ];

    # The socket WSLg publishes for the Windows-side daemon
    environment.sessionVariables.PULSE_SERVER = "unix:/mnt/wslg/PulseServer";
  };
}
