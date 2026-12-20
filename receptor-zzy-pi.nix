# Importar solo en la configuración de Zzy.
{ config, lib, pkgs, ... }:
let
  keyFile = ./zzy-pi-backup.pub;
  publicKey = if builtins.pathExists keyFile then lib.removeSuffix "\n" (builtins.readFile keyFile) else "";
  source = "100.111.0.81";
  authorizedKey = ''restrict,from="${source}" ${publicKey}'';
  receiver = "100.116.130.11";
  allowedUser = "zzy-backup@${source}";
  addresses = [{ addr = receiver; port = 22; }];
  backups = "/home/fv/Files/Backups";
  repository = "${backups}/zzy-pi-integral";
  root = "/run/zzy-pi-sftp";
  view = "${root}/repositorio";
  storageService = "zzy-backup-storage.service";
in
{
  assertions = [
    {
      assertion = builtins.match "ssh-ed25519 [A-Za-z0-9+/=]+( [^[:cntrl:]]*)?" publicKey != null;
      message = "Zzy-pi: agrega una sola clave pública Ed25519 dedicada en zzy-pi-backup.pub.";
    }
    {
      assertion = config.services.openssh.listenAddresses == addresses
        && config.services.openssh.settings.AllowUsers == [ allowedUser ];
      message = "Zzy-pi: el receptor necesita un único socket Tailscale y una única cuenta admitida.";
    }
    {
      assertion = config.users.users.zzy-backup.openssh.authorizedKeys.keys == [ authorizedKey ]
        && config.users.users.zzy-backup.openssh.authorizedKeys.keyFiles == [ ];
      message = "Zzy-pi: la cuenta SFTP admite únicamente la clave dedicada de la Pi.";
    }
  ];

  environment.systemPackages = [ pkgs.restic ];
  users.groups.zzy-backup = { };
  users.users.zzy-backup = {
    isSystemUser = true;
    group = "zzy-backup";
    home = "/";
    createHome = false;
    useDefaultShell = true;
    openssh.authorizedKeys.keys = [ authorizedKey ];
  };

  services.openssh = {
    enable = true;
    startWhenNeeded = true;
    listenAddresses = addresses;
    openFirewall = false;
    allowSFTP = true;
    authorizedKeysInHomedir = false;
    settings = {
      AllowUsers = [ allowedUser ];
      PubkeyAuthentication = true;
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
    extraConfig = lib.mkAfter ''
      Match User zzy-backup
        AuthenticationMethods publickey
        AuthorizedKeysFile /etc/ssh/authorized_keys.d/zzy-backup
        AuthorizedKeysCommand none
        TrustedUserCAKeys none
        ChrootDirectory ${root}
        ForceCommand internal-sftp -d /repositorio -u 077
        DisableForwarding yes
        PermitTTY no
      Match all
    '';
  };
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];

  systemd.sockets.sshd.socketConfig.FreeBind = true;
  systemd.services."sshd@" = {
    requires = [ storageService ];
    after = [ storageService ];
    serviceConfig.BindPaths = [ "${repository}:${view}:norbind" ];
  };
  systemd.services.zzy-backup-storage = {
    description = "Preparar el directorio exclusivo del respaldo de Zzy-pi";
    after = [ "systemd-tmpfiles-setup.service" ];
    unitConfig.RequiresMountsFor = backups;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    path = [ pkgs.coreutils ];
    script = ''
      set -eu
      if [ "$(realpath -e -- ${lib.escapeShellArg backups})" != ${lib.escapeShellArg backups} ] ||
          [ ! -d ${lib.escapeShellArg backups} ] ||
          [ "$(stat -c %U -- ${lib.escapeShellArg backups})" != fv ]; then
        echo "Se requiere /home/fv/Files/Backups, un directorio existente de fv en la ruta física indicada." >&2
        exit 1
      fi

      repo=${lib.escapeShellArg repository}
      if [ ! -e "$repo" ] && [ ! -L "$repo" ]; then
        install -d -o zzy-backup -g zzy-backup -m 0700 -- "$repo"
      fi
      if [ ! -d "$repo" ] || [ "$(realpath -e -- "$repo")" != "$repo" ] ||
          [ "$(stat -c '%U:%G:%a' -- "$repo")" != zzy-backup:zzy-backup:700 ]; then
        echo "Revisar el subdirectorio zzy-pi-integral existente. Se requiere un directorio físico 0700 de zzy-backup." >&2
        exit 1
      fi
    '';
  };
  systemd.tmpfiles.rules = [
    "d ${root} 0755 root root -"
    "d ${view} 0555 root root -"
  ];
}
