# AriaNg：aria2 的本地网页界面，只监听 127.0.0.1:6888。
# 打开 http://127.0.0.1:6888/ 后，在 AriaNg 的“设置”里只需填一次：
#   Aria2 RPC 地址：http://127.0.0.1:6800/jsonrpc
#   Aria2 RPC 密钥：~/.config/aria2/rpc-secret 的内容
{ pkgs, ... }:
{
  systemd.user.services.ariang = {
    Unit = {
      Description = "AriaNg web UI for aria2";
    };
    Service = {
      ExecStart = "${pkgs.python3}/bin/python3 -m http.server 6888 --bind 127.0.0.1 --directory ${pkgs.ariang}/share/ariang";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
