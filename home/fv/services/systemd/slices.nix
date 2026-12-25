{ ... }:

{
  # Preserve upstream systemd/UWSM slice definitions using drop-ins.
  # Experimental relative weights; validate under contention on Zzy.
  xdg.configFile."systemd/user/session.slice.d/50-zzy-resources.conf".text = ''
    [Slice]
    CPUWeight=200
    IOWeight=200
  '';
  xdg.configFile."systemd/user/app.slice.d/50-zzy-resources.conf".text = ''
    [Slice]
    CPUWeight=100
    IOWeight=100
  '';
  xdg.configFile."systemd/user/background.slice.d/50-zzy-resources.conf".text = ''
    [Slice]
    CPUWeight=50
    IOWeight=50
  '';
}
