{ config, lib, pkgs, ... }:

# When the session dims, locks and blanks.
#
# Ambxst ships an aggressive default ladder in config/defaults/system.js: dim
# at 150s, lock at 300s, screen off at 330s, suspend at 1800s. Five and a half
# minutes to a dark screen is short enough to hit while reading, which is the
# complaint this file answers.
#
# Blanking also costs more here than the interruption. niri logs the panel as
# "disconnecting connector: eDP-1" when the output powers off, and the Qt
# Wayland client in the shell crashes on the way back — three of the four
# quickshell SIGSEGVs on the day this was written landed two seconds after a
# "connecting connector" line. Fewer blanks is fewer crashes until that is
# fixed upstream.
#
# Why this is rendered rather than written through xdg.configFile, unlike
# general.json next door: Config.qml runs every module's file through
# ConfigValidator and writes the merged result straight back when it differs
# from what was read, so a read-only store symlink would make the shell fail
# that write on every start. The file has to stay writable.
#
# Only .idle.listeners is touched, and that is enough because of how the
# validator merges: arrays are kept verbatim, missing keys are filled in from
# the defaults. So lock_cmd and the sleep hooks in .idle.general keep coming
# from upstream rather than being frozen here, and a key Ambxst adds later
# arrives on its own.
#
# The consequence to know about, the same one theme.nix carries: idle timings
# changed through the shell's Settings GUI are overwritten on the next rebuild.

let
  # ~/.config/ambxst/**config**, not ~/.config/ambxst. Everything Config.qml
  # reads lives one level down — `property string configDir: … + "/ambxst/config"`
  # — and this file used to write the directory above it, where nothing reads.
  # So none of the timings below were ever in force: the session ran on the
  # preset in assets/presets/Ambxst Default/system.json, which dims at 150s.
  # That is the "the screen fades every couple of minutes" this file was
  # written to answer, still happening after it was written.
  #
  # The old path is not cleaned up here. ~/.config/ambxst/system.json is a
  # stray file now, harmless, and deleting other people's files from an
  # activation script is worse than leaving one behind.
  configDir = "${config.xdg.configHome}/ambxst/config";
  systemJson = "${configDir}/system.json";

  # Upstream's dim → lock → off ordering, moved out to where it stops getting
  # in the way. The screen is the number that was asked for: it goes dark at
  # fifteen minutes, not at five and a half. The dim is deliberately a minute
  # ahead of it — it is the warning that the screen is about to go, and
  # brightness comes back on the first input. The lock stays just inside the
  # blank rather than after it, so the session is never locked with the panel
  # still lit, and `ambxst screen off` is never the thing that races a lock
  # surface onto a display it just powered down. Suspend is left at upstream's
  # half hour.
  listeners = [
    {
      timeout = 840; # 14 min
      onTimeout = "ambxst brightness 10 -s";
      onResume = "ambxst brightness -r";
    }
    {
      timeout = 895; # 14:55
      onTimeout = "loginctl lock-session";
    }
    {
      timeout = 900; # 15 min
      onTimeout = "ambxst screen off";
      onResume = "ambxst screen on";
    }
    {
      timeout = 1800; # 30 min, unchanged
      onTimeout = "ambxst suspend";
    }
  ];

  listenersJson = pkgs.writeText "ambxst-idle-listeners.json" (builtins.toJSON listeners);

  applyIdle = pkgs.writeShellApplication {
    name = "ambxst-apply-idle";
    runtimeInputs = [ pkgs.jq pkgs.coreutils ];
    text = ''
      install -d -m700 ${lib.escapeShellArg configDir}
      target=${lib.escapeShellArg systemJson}

      # Through a temporary file, because the shell watches this path and
      # reloads the idle listeners as soon as it changes
      tmp="$(mktemp "${configDir}/.system.json.XXXXXX")"

      if [ -s "$target" ] && jq -e . "$target" >/dev/null 2>&1; then
        # Patch in place, so anything the Settings GUI wrote to the rest of the
        # file survives
        jq --slurpfile l ${listenersJson} '.idle.listeners = $l[0]' "$target" > "$tmp"
      else
        # Absent or unparseable: the smallest file that says only this much.
        # The shell fills in every other key from its defaults on first read.
        jq -n --slurpfile l ${listenersJson} '{idle: {listeners: $l[0]}}' > "$tmp"
      fi

      mv -f "$tmp" "$target"
    '';
  };
in
{
  home.packages = [ applyIdle ];

  home.activation.ambxstIdle = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe applyIdle}
  '';
}
