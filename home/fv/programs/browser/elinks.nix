{ pkgs, ... }:

{
  home.packages = [ pkgs.elinks ];

  home.sessionVariables = {
    WTF_OPENER = "elinks";
  };
}
