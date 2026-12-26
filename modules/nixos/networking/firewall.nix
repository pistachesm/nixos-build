{ ... }:

{
  networking = {
    nftables.enable = true;
    firewall = {
      enable = true;
      extraInputRules = ''
        # Moonlight: home IPv4 subnet and tailnet.
        iifname "wlan0" ip saddr 192.168.100.0/24 tcp dport { 47984, 47989, 48010 } accept
        iifname "wlan0" ip saddr 192.168.100.0/24 udp dport { 47998-48000, 48002, 48010 } accept
        iifname "tailscale0" tcp dport { 47984, 47989, 48010 } accept
        iifname "tailscale0" udp dport { 47998-48000, 48002, 48010 } accept

        # Steam local game transfers.
        iifname "wlan0" ip saddr 192.168.100.0/24 tcp dport 27040 accept
        iifname "wlan0" ip saddr 192.168.100.0/24 udp dport { 10400, 10401 } accept
      '';
    };
  };
}
