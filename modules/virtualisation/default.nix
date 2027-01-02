{ pkgs, config, user, ... }:
# let
#   socketPath = "${config.services.traefik.dataDir}/podman.sock";
# in
{
  # docker as container backend
  virtualisation.oci-containers.backend = "docker";
  virtualisation = {
    docker.enable = true;
    virtualbox = {
      host.enable = true;
    };
  };
  services.traefik = {
    enable = true;
    group = "docker";
    staticConfigOptions = {
      entryPoints.web.address = ":80";
      providers.docker = {
        endpoint = "unix:///var/run/docker.sock";
        exposedByDefault = false;
      };
    };
    # 主机上的用户级服务没有 Docker 标签，用 file provider 加本机域名。
    # 只在 .localhost 下匹配，其他设备访问要走 Tailscale。
    dynamicConfigOptions = {
      http.routers = {
        openlist = {
          rule = "Host(`openlist.localhost`)";
          entryPoints = [ "web" ];
          service = "openlist-host";
        };
        # aria2 的网页入口是 AriaNg；RPC 本身仍是 127.0.0.1:6800。
        aria2 = {
          rule = "Host(`aria2.localhost`)";
          entryPoints = [ "web" ];
          service = "aria2-ui-host";
        };
      };
      http.services = {
        "openlist-host".loadBalancer.servers = [ { url = "http://127.0.0.1:5244"; } ];
        "aria2-ui-host".loadBalancer.servers = [ { url = "http://127.0.0.1:6888"; } ];
      };
    };
  };
  users.users.${user} = {
    extraGroups = [ "libvirtd" "docker" "vboxusers" ];
  };

  # podman as container backend
  # virtualisation.oci-containers.backend = "podman";
  # virtualisation = {
  #   podman = {
  #     enable = true;
  #   };
  #   virtualbox = {
  #     host.enable = true;
  #   };
  # };
  # services.traefik = {
  #   enable = true;
  #   group = "podman";
  #   staticConfigOptions = {
  #     providers.docker = {
  #       endpoint = "unix://run/podman/podman.sock";
  #     };
  #   };
  # };
  # users.users.${user} = {
  #   extraGroups = [ "libvirtd" "podman" "vboxusers" ];
  # };
}
