{ ... }:

{
  # Experimental zram-oriented tuning; validate under memory pressure.
  boot.kernel.sysctl = {
    "vm.swappiness" = 100;
    "vm.page-cluster" = 0;
  };
}
