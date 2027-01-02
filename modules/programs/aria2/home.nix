# aria2 RPC，供 OpenList 使用（只在这台 home 主机启用）。
# - 前端“本地设置”里的 Aria2 RPC URL/密钥：把云盘文件下载到本机（“发送到 Aria2”）
# - 后台“其他设置 → Aria2”：离线下载（外部 URL → 网盘）
# RPC 密钥只存在本机 ~/.config/aria2/rpc-secret（600），不进 Nix store。
# 前端通过浏览器直接 POST 到 RPC，因此必须开 --rpc-allow-origin-all（aria2 1.37 支持预检）。
{ config, lib, pkgs, ... }:
let
  secretFile = "${config.xdg.configHome}/aria2/rpc-secret";
  start = pkgs.writeShellScript "aria2-rpc-start" ''
    set -eu
    if [ ! -s ${secretFile} ]; then
      echo "aria2: missing RPC secret file: ${secretFile}" >&2
      exit 1
    fi
    exec ${lib.getExe pkgs.aria2} \
      --enable-rpc \
      --rpc-listen-all=false \
      --rpc-listen-port=6800 \
      --rpc-allow-origin-all=true \
      --rpc-secret="$(cat ${secretFile})" \
      --dir="${config.home.homeDirectory}/Downloads" \
      --continue=true \
      --file-allocation=none \
      --max-concurrent-downloads=4 \
      --split=8 \
      --max-connection-per-server=8 \
      --min-split-size=4M
  '';
in
{
  systemd.user.services.aria2 = {
    Unit = {
      Description = "aria2 RPC for OpenList";
    };
    Service = {
      ExecStart = "${start}";
      Restart = "on-failure";
      RestartSec = 5;
      LimitNOFILE = 65536;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
