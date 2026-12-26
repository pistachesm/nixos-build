
{ pkgs, ... }:

{
  home.packages = [
    (pkgs.writeShellApplication {
      name = "wtf";

      bashOptions = [];

      runtimeInputs = with pkgs; [
        bash
        coreutils
        gnugrep
        gnused
        nix
        nix-search-cli
        nix-index
        jq
        curl
        fzf
        bat
        glow
        pandoc
        texinfo
        tealdeer
        man-db
        less
        elinks
        wl-clipboard
        xdg-utils
      ];

      # Validate Bash syntax without running ShellCheck.
      checkPhase = ''
        ${pkgs.bash}/bin/bash -n "$target"
      '';

      text = builtins.readFile ./wtf.sh;
    })
  ];
}

