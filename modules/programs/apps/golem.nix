{ config, pkgs, ... }:

let
  pname = "golem";
  version = "1.6.8";

  # GOLEM (formerly GodotHub) — a project/engine launcher for Godot. It is not
  # in nixpkgs, and upstream only publishes binaries, so the released AppImage
  # is wrapped here. Release artefacts are still named GodotHub: the frontend
  # was renamed in v1.6.6 but the backend, binary and app id were not.
  src = pkgs.fetchurl {
    url = "https://github.com/Rykode/Golem/releases/download/v${version}/GodotHub-${version}-linux-amd64.AppImage";
    hash = "sha256-EPFlTYip0M/g6tvJMz2+TiTBTf/J9gpYcMfI391+ZIk=";
  };

  # Unpacked copy of the image, used only to lift the desktop entry and icon
  # out of it — wrapType2 installs the binary but not the metadata.
  contents = pkgs.appimageTools.extract { inherit pname version src; };

  golem = pkgs.appimageTools.wrapType2 {
    inherit pname version src;

    # The app is Flutter/GTK rather than Tauri. appimageTools' default FHS
    # environment already carries gtk3, pango, harfbuzz and the rest, but
    # libflutter_linux_gtk.so links libepoxy and libstdc++ directly and those
    # are only present transitively, via RPATHs the AppImage's own libraries
    # do not have.
    #
    # vulkan-loader/libglvnd/alsa-lib come along for the engines: GOLEM's whole
    # purpose is downloading official Godot builds and launching them, and the
    # child processes inherit this sandbox, so the upstream binaries find a
    # working loader here that they would not find on bare NixOS. git is in for
    # the same reason — the launcher shells out to it for its repo integration.
    extraPkgs = pkgs: with pkgs; [
      libepoxy
      stdenv.cc.cc.lib
      vulkan-loader
      libglvnd
      alsa-lib
      git
    ];

    extraInstallCommands = ''
      install -Dm444 ${contents}/Ryko.GodotHub.desktop \
        -t $out/share/applications
      install -Dm444 ${contents}/usr/share/icons/hicolor/256x256/apps/Ryko.GodotHub.png \
        -t $out/share/icons/hicolor/256x256/apps

      # Exec points at the in-image binary name, which is not what wrapType2
      # installs. Name follows the v1.6.6 rename so the launcher shows what the
      # project now calls itself; StartupWMClass is left alone because it has to
      # keep matching the window's actual class.
      substituteInPlace $out/share/applications/Ryko.GodotHub.desktop \
        --replace-fail 'Exec=godothub' "Exec=${pname}" \
        --replace-fail 'Name=GodotHub' 'Name=GOLEM'
    '';

    meta = {
      description = "Project, engine and template launcher for Godot (formerly GodotHub)";
      homepage = "https://github.com/Rykode/Golem";
      license = pkgs.lib.licenses.mit;
      platforms = [ "x86_64-linux" ];
      mainProgram = pname;
    };
  };
in
{
  home.packages = [ golem ];
}
