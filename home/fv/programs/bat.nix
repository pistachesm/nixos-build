{ pkgs, ... }:

{
  
  programs.bat = {
    enable = true;
    config = {
	  theme = "1337";
	  style = "full";
	};
  };
  
  home.packages = [ 
    pkgs.bat-extras.prettybat
  ];

}
