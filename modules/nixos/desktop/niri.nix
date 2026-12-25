{ config, pkgs, ... }:

{
  
  programs.niri = {
    enable = true;
    package = pkgs.niri;
    useNautilus = false;
  };
  
  systemd.user.services.niri.enableDefaultPath = false;

}
