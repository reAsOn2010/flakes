{ config, lib, pkgs, inputs, user, ... }:
{
  environment.systemPackages = with pkgs; [
    scrcpy
    android-tools
  ];
  users.users.${user}.extraGroups = ["adbusers"];

  # NixOS 默认给的是 pkgs.waydroid（iptables-legacy 后端）。
  # 但 6.17+ 内核不再提供 ip_tables 模块，waydroid-net.sh 里
  # `command -v iptables-legacy` 命中后必然失败，容器起不来。
  # nixpkgs 已经提供了 nft 变体（LXC_USE_NFT=true），直接用它。
  # 注：模块只在 networking.nftables.enable = true 时才自动选这个包。
  virtualisation.waydroid.package = pkgs.waydroid-nftables;
  virtualisation.waydroid.enable = true;
  # virtualisation.oci-containers.containers = {
  #   redroid = {
  #     image = "redroid/redroid:11.0.0-latest";
  #     ports = [ "5555:5555" ];
  #     volumes = [ "/home/${user}/Documents/redroid:/data" ];
  #     extraOptions = ["--privileged"];
  #     cmd = [
  #       # "androidboot.redroid_width=1024"
  #       # "androidboot.redroid_height=768"
  #       "androidboot.redroid_gpu_mode=host"
  #       # "androidboot.redroid_dpi=480"
  #       "andriodboot.redriod_fps=30"
  #       "andriodboot.use_memfd=true"
  #     ];
  #   };
  # };
}
