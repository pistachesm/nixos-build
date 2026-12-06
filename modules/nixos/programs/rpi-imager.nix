{ pkgs, lib, ... }:

let
  imager = pkgs.rpi-imager;

  launcher = pkgs.writeShellScriptBin "rpi-imager-admin" ''
    exec /run/wrappers/bin/pkexec ${pkgs.coreutils}/bin/env \
      QT_QPA_PLATFORM=wayland \
      WAYLAND_DISPLAY="$WAYLAND_DISPLAY" \
      XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
      ${lib.getExe imager} "$@"
  '';

  desktopItem = pkgs.makeDesktopItem {
    name = "rpi-imager-admin";
    desktopName = "Raspberry Pi Imager (Admin)";
    comment = "Write operating system images to storage devices";
    exec = "${lib.getExe launcher}";
    icon = "rpi-imager";
    categories = [ "Utility" ];
    terminal = false;
  };

in
{
  environment.systemPackages = [
    imager
    launcher
    desktopItem
  ];
}

