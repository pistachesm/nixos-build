{ ... }:

{
  # Experimental zram-oriented tuning; validate under memory pressure.
  boot.kernel.sysctl = {
    "vm.swappiness" = 100;
    "vm.page-cluster" = 0;
  };

  # Propagate the session's best-effort protection through its ancestors.
  environment.etc."systemd/system/user.slice.d/50-zzy-memory.conf".text = ''
    [Slice]
    MemoryLow=384M
  '';
  environment.etc."systemd/system/user-1000.slice.d/50-zzy-memory.conf".text = ''
    [Slice]
    MemoryLow=384M
  '';
  environment.etc."systemd/system/user@1000.service.d/50-zzy-memory.conf".text = ''
    [Service]
    MemoryLow=384M
  '';
}
