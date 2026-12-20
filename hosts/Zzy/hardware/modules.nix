{ modulesPath, config, pkgs, ... }:

{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot = {
    initrd = {
      availableKernelModules = [
        "nvme"
        "xhci_pci"
        "usb_storage"
        "sd_mod"
        "rtsx_pci_sdmmc"
        "thunderbolt"
      ];
      kernelModules = [ "zenpower" "amdgpu" "ideapad_laptop" ];
    };

    kernelModules = [ "kvm-amd" ];
    extraModulePackages = [ config.boot.kernelPackages.zenpower ];

	blacklistedKernelModules = [ "k10temp" ];
  };
}
