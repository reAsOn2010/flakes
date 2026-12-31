{ config, lib, pkgs, unstable, ... }:
let
  # RustDesk 的 Wayland 屏幕捕获依赖 GStreamer 的 pipewiresrc，但 nixpkgs
  # 的 rustdesk wrapper 只带了 gstreamer 和 gst-plugins-base 的插件目录，
  # pipewiresrc 实际由 pipewire 包提供。这里在现有 wrapper 外再包一层，把
  # 同一 nixpkgs 版本的 pipewire 插件目录加进 GST_PLUGIN_SYSTEM_PATH_1_0，
  # 避免用系统里 1.26/1.6.6 的插件去配 rustdesk 的 1.28.9 GStreamer。
  rustdesk = pkgs.symlinkJoin {
    name = "rustdesk-with-pipewire-gst";
    paths = [ unstable.rustdesk ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm -f $out/bin/rustdesk
      makeWrapper ${unstable.rustdesk}/bin/rustdesk $out/bin/rustdesk \
        --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : ${unstable.pipewire}/lib/gstreamer-1.0
    '';
  };
in
{
  environment.systemPackages = [ rustdesk ];

  # RustDesk 的 Wayland 键鼠注入依赖 root 的 --service（打开 /dev/uinput 并通过
  # /tmp/RustDesk-service/ipc_uinput_* 提供 IPC）；只跑用户的 --server 时画面能看但
  # 输入不生效。服务会自己发现当前图形会话并拉起该用户的 --server，所以不再在
  # Hyprland 里重复启动 --server。
  systemd.services.rustdesk = {
    description = "RustDesk";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" "systemd-user-sessions.service" ];
    path = with pkgs; [
      sudo
      procps
      gnugrep
      gawk
      coreutils
      findutils
      systemd
    ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${rustdesk}/bin/rustdesk --service";
      Restart = "always";
      RestartSec = 5;
      KillMode = "mixed";
      TimeoutStopSec = 30;
      LimitNOFILE = 100000;
      Environment = [
        "PULSE_LATENCY_MSEC=60"
        "PIPEWIRE_LATENCY=1024/48000"
      ];
    };
  };
}
