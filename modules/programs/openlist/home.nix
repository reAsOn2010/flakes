# OpenList（AList 社区分支）常驻为用户级服务。
# 只在本机 home 主机启用；需要在 pat 上也跑时，在 hosts/pat/home.nix 里加同样的 import。
{ config, lib, pkgs, ... }:
let
  # --data 就是最终数据目录：cookie、config.json、数据库都落在这里，不进 Nix store。
  dataDir = "${config.xdg.dataHome}/openlist";

  # systemd 会先 chdir 到 WorkingDirectory 再跑 ExecStartPre，目录不存在会直接
  # 失败（status=200/CHDIR）。所以不用 WorkingDirectory，改由 wrapper 自己建
  # 目录并 cd 进去——也顺带保证 cwd 与 --data 一致，绕开上游的 SQLite 路径问题。
  start = pkgs.writeShellScript "openlist-start" ''
    mkdir -p ${dataDir}
    cd ${dataDir}
    exec ${lib.getExe pkgs.openlist} --data ${dataDir} server
  '';
in
{
  systemd.user.services.openlist = {
    Unit = {
      Description = "OpenList (AList fork) - netdisk mount";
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
