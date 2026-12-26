{ ... }:

# Which terminal the shell itself launches.
#
# Ambxst defaults general.terminal to "kitty", which this configuration does
# not install — so every shell-initiated terminal action (the launcher's open
# terminal, the tools menu, anything going through terminalCommand) silently
# failed. The Win+Return binding in hosts/laptop/niri.nix spawns Ghostty
# directly and was unaffected, which is what hid this.
#
# terminalCommand is left at its upstream default of "$TERMINAL -e $COMMAND";
# Ghostty takes -e the same way kitty does, so the template still holds.

let
  general = {
    terminal = "ghostty";
    terminalAdvanced = false;
  };
in
{
  xdg.configFile."ambxst/general.json".text = builtins.toJSON general;
}
