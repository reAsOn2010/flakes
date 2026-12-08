{ config, lib, pkgs, ... }:
{
  virtualisation.oci-containers.containers = {
    it-tools = {
      image = "corentinth/it-tools";
      extraOptions = [
        "--label=traefik.enable=true"
        "--label=traefik.http.routers.tools.rule=Host(`tools.localhost`)"
        "--label=traefik.http.routers.tools.entrypoints=web"
        "--label=traefik.http.services.tools.loadbalancer.server.port=80"
      ];
    };
  };
}
