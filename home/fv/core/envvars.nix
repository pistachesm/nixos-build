{ ... }:

{
  
  home = { 

    sessionVariables = {
      NIX_TEST = "funciona";
      RUST_BACKTRACE= "1";
	  NIXOS_OZONE_WL = "1";
	  EDITOR = "nvim";
	  VISUAL = "nvim";
	  SUDO_EDITOR = "nvim";
	  PAGER = "bat";
	  MANPAGER = "bat -l man -p";
	  MANROFFOPT = "-c";
	  BROWSER = "zen-beta";
	  KITTY_ENABLE_WAYLAND = "1";
	  KITTY_SHELL_INTEGRATION = "enabled";
	  TERMINAL = "kitty";
	  QT_QPA_PLATFORM = "wayland;xcb";
	  LESS = "-R -i -M";

	  # WTF · Knowledge Explorer
      WTF_PREVIEWER = "bat --color=always --paging=never";
      WTF_MARKDOWN_READER = "glow -p";
      WTF_OPENER = "elinks";
      WTF_CLIPBOARD = "wl-copy";
      WTF_HTML_CONVERTER = "pandoc -f html -t gfm";
	};

  };
}
