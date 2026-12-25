{ pkgs, lib, ... }:

{
  home.packages = with pkgs; [
    
	# Lenguages.
	nodejs_24
	python316
    
	#Cheat sheet for commands.
	tealdeer
	
	# Document viewer.
	zathura
    
	# Utilities.
	p7zip
	unzip
	unrar
	playerctl
	duf
	wlr-randr
	fzf
	jq
	pandoc
	glow
    
	# Libraries.
	libsForQt5.qt5ct
	libnotify
	imagemagick
	libva
	libpciaccess
	rocmPackages.amdsmi
	amd-blis

    # Messaging client.
	ferdium

	# Office suite
	onlyoffice-desktopeditors
  ];
}
