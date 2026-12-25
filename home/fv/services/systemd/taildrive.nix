
{ pkgs, config, ... }:

let
  mountPoint = "${config.home.homeDirectory}/Files/Cloud";
in
{
  home.packages = [ pkgs.rclone ];

  systemd.user.services.taildrive = {
    Unit = {
      Description = "Zzy Cloud - Tailscale Taildrive";
      StartLimitIntervalSec = 0;
    };

    Install = {
      WantedBy = [ "default.target" ];
    };

    Service = {
      Type = "simple";
      Slice = "background.slice";

      Environment = "PATH=/run/wrappers/bin:${pkgs.fuse3}/bin:/run/current-system/sw/bin";

      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${mountPoint}";

      ExecStart = ''
        ${pkgs.rclone}/bin/rclone mount zzy-pi: ${mountPoint} \
          --vfs-cache-mode writes \
          --vfs-cache-max-size 2G \
          --vfs-cache-max-age 24h \
          --dir-cache-time 1m
      '';

      ExecStop = "/run/wrappers/bin/fusermount3 -u ${mountPoint}";

      Restart = "on-failure";
      RestartSec = 15;
    };
  };
}

