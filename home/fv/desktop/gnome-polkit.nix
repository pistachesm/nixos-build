{ ... }:

{

  systemd.user.services.polkit-gnome.Service.Slice = "session.slice";

  services.polkit-gnome.enable = true;

}
