{ ... }:

{
  imports = [
    ./core
    ./desktop
    ./packages.nix
    ./programs
    ./services
    ./scripts
  ];

  home.username = "fv";
  home.homeDirectory = "/home/fv";
  home.stateVersion = "26.05";
}
