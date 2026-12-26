{ ... }:

{
  # Experimental zram-oriented tuning; validate under memory pressure.
  boot.kernel.sysctl = {
    "vm.swappiness" = 100;
    "vm.page-cluster" = 0;
  };

  # Extend vendor units rather than replacing their definitions.
  systemd.slices."user" = {
    overrideStrategy = "asDropin";
    sliceConfig.MemoryLow = "384M";
  };
  systemd.slices."user-1000" = {
    overrideStrategy = "asDropin";
    sliceConfig.MemoryLow = "384M";
  };
  systemd.services."user@1000" = {
    overrideStrategy = "asDropin";
    serviceConfig.MemoryLow = "384M";
  };
}
