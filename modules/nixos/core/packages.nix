{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    wget
    curl
    tree
	nix-search-cli
    coreutils
	coreboot-utils
    e2fsprogs
    dosfstools
    efibootmgr
    pciutils
    linux-firmware
    clinfo
	hwinfo
    brightnessctl
    bubblewrap
    nvme-cli
	openssh
	lm_sensors
	nvtop
	vulkan-tools
	mesa-demos
	util-linux
	libdrm
	amdgpu_top
	rpi-imager
	f3
	fio
  ];
}
