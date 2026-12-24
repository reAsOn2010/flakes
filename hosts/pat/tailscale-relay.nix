{ pkgs, ... }:
let
  ddnsHost = "pat-office-wan.pat-edu.org";
  relayPort = 40000;
in
{
  # 公司这台机器作为 Tailscale Peer Relay：
  # 路由器只需把 UDP 40000 转发到本机 40000，本机防火墙已放行 32768-65535。
  # 首次启用后需要手动 `sudo tailscale up` 让本机加入 tailnet，
  # 并在 tailnet ACL 里给使用方授予 tailscale.com/cap/relay 能力。
  services.tailscale = {
    enable = true;
    extraSetFlags = [
      "--relay-server-port=${toString relayPort}"
    ];
  };

  # peer relay 的 static endpoint 只接受 IP:port（不接受域名），而公网 IP 是浮动的。
  # 用这个 timer 定期解析 DDNS，把最新的 公网IP:40000 同步进 tailscale prefs。
  systemd.services.tailscale-relay-endpoint = {
    description = "Keep Tailscale peer relay static endpoint in sync with DDNS";
    wants = [ "tailscaled.service" "network-online.target" ];
    after = [ "tailscaled.service" "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig.Type = "oneshot";
    script = ''
      set -eu
      ip="$(${pkgs.getent}/bin/getent ahostsv4 ${ddnsHost} | ${pkgs.gawk}/bin/awk 'NR == 1 { print $1 }')"
      if [ -z "$ip" ]; then
        echo "${ddnsHost}: no IPv4 address returned; keeping current relay endpoint" >&2
        exit 0
      fi

      endpoint="$ip:${toString relayPort}"
      prefs="$(${pkgs.tailscale}/bin/tailscale debug prefs 2>/dev/null || true)"
      currentPort="$(${pkgs.jq}/bin/jq -r '.RelayServerPort // empty' <<< "$prefs" 2>/dev/null || true)"
      currentEndpoint="$(${pkgs.jq}/bin/jq -r '.RelayServerStaticEndpoints // [] | join(",")' <<< "$prefs" 2>/dev/null || true)"

      if [ "$currentPort" != "${toString relayPort}" ] || [ "$currentEndpoint" != "$endpoint" ]; then
        ${pkgs.tailscale}/bin/tailscale set \
          --relay-server-port=${toString relayPort} \
          --relay-server-static-endpoints="$endpoint"
        echo "peer relay endpoint -> $endpoint"
      fi
    '';
  };

  systemd.timers.tailscale-relay-endpoint = {
    description = "Refresh Tailscale peer relay endpoint from DDNS";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "5min";
      Unit = "tailscale-relay-endpoint.service";
    };
  };
}
