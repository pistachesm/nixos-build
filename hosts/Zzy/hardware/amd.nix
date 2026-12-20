{ pkgs, config, ... }:

{
  hardware = {
    enableRedistributableFirmware = true;

    cpu.amd = {
      ryzen-smu.enable = true;
      updateMicrocode = true;
    };

    amdgpu = {
      initrd.enable = true;
      opencl.enable = true;
      overdrive = {
        enable = true;
		ppfeaturemask = "0xfff7ffff";
	  };
	};

    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        mesa.opencl
        libvdpau-va-gl
      ];
    };
  };

  services.frigate.vaapiDriver = "radeonsi";
}
