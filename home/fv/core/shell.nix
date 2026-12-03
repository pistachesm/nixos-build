{ ... }:

{
  home.shell.enableBashIntegration = true;

  programs.bash = {
    enable = true;
    enableCompletion = true;
    
    shellAliases = {
	  
	  # New ls.
      ls = "eza";
      lsa = "eza -a";
      lsl = "eza -al";
      lst = "eza -lTa -L 2";
      lstx = "eza -lTa -L 4";
      
	  # Utilities.
	  tmp = ''cd "$(mktemp -d /tmp/temporal.XXXXXX)"'';
	  jctl = "sudo journalctl -p 3 -xb";

	  # QoL.
	  rm = "rm -I";
	  cp = "cp -v";
	  mv = "mv -v";
      mkdir = "mkdir -pv";
      
	  # Tool's aliases.  
	  diff = "kitty +kitten diff";
	  wtf = "cht.sh";
	  cpr = "rsync -avh --info=progress2";
	  performance = "sudo tlpctl set performance";
	  balanced = "sudo tlpctl set balanced";
	  power-saver = "sudo tlpctl set power-saver";

	  # Nix package manager aliases.
	  nix-switch = "sudo nixos-rebuild switch --flake /home/fv/Code/nixos-build#Zzy";
	  nix-test = "sudo nixos-rebuild test --flake /home/fv/Code/nixos-build#Zzy";
	  nix-check = "sudo nix flake check /home/fv/Code/nixos-build#Zzy";
	  nix-update = "sudo nix flake update /home/fv/Code/nixos-build#Zzy";
	  buildir = "cd ~/Code/nixos-build";
	  
	};
    
    bashrcExtra = ''
      set -o noclobber
      bind '"\e[A": history-search-backward'
      bind '"\e[B": history-search-forward'
      shopt -s histappend
	  PROMPT_COMMAND="history -a; history -n; $PROMPT_COMMAND"
    '';

    initExtra = ''
      
      fastfetch

    '';

    historyControl = [ "erasedups" "ignorespace" ];
    historyFileSize = 20000;
	historySize = 20000;
    };

}
