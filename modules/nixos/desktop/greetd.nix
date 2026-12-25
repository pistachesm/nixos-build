{ config, pkgs, ... }:

let
  sessions = "${config.services.displayManager.sessionData.desktops}/share/wayland-sessions";
in
{
  services.greetd = {
    enable = true;
    useTextGreeter = true;

    settings.default_session = {
      command = "${pkgs.tuigreet}/bin/tuigreet "
        + "--sessions ${sessions} "
        + "--remember --remember-session "
        + "--cmd '${pkgs.uwsm}/bin/uwsm start -F -- "
        + "/run/current-system/sw/bin/niri --session'";
      user = "greeter";
    };
  };
}
