{ ... }:

{
  
  powerManagement.enable = true;
  
  services.upower.enable = true;

  services.tlp = {
    enable = true;

    pd.enable = true;

    settings = {
      TLP_AUTO_SWITCH = 2;

      TLP_PROFILE_AC = "PRF";
      TLP_PROFILE_BAT = "BAL";

	  START_CHARGE_THRESH_BAT1 = 0;
	  STOP_CHARGE_THRESH_BAT1 = 1;
    };
  };

  services.power-profiles-daemon.enable = false;

}
