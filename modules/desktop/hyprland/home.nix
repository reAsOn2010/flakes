{ config, lib, pkgs, inputs, hostName, ... }:
let
  hosts = import ./hosts.nix { inherit pkgs hostName; };
  lua = lib.generators.mkLuaInline;
  dsp = {
    exec = cmd: lua ''hl.dsp.exec_cmd("${cmd}")'';
    close = lua "hl.dsp.window.close()";
    exit = lua "hl.dsp.exit()";
    float = lua ''hl.dsp.window.float({ action = "toggle" })'';
    fullscreen = lua "hl.dsp.window.fullscreen()";
    pseudo = lua "hl.dsp.window.pseudo()";
    layout = msg: lua ''hl.dsp.layout("${msg}")'';
    focus = dir: lua ''hl.dsp.focus({ direction = "${dir}" })'';
    swap = dir: lua ''hl.dsp.window.swap({ direction = "${dir}" })'';
    toggleSpecial = name: lua ''hl.dsp.workspace.toggle_special("${name}")'';
    moveToSpecial = name: lua ''hl.dsp.window.move({ workspace = "special:${name}" })'';
    focusWorkspace = ws: lua ''hl.dsp.focus({ workspace = "${toString ws}" })'';
    moveToWorkspace = ws: lua ''hl.dsp.window.move({ workspace = "${toString ws}" })'';
    drag = lua "hl.dsp.window.drag()";
    resize = lua "hl.dsp.window.resize()";
    sendshortcut = mod: key: lua ''hl.dsp.send_shortcut({ mods = "${mod}", key = "${key}" })'';
  };
  bind = keys: dispatcher: { _args = [keys dispatcher]; };
  bindOpts = keys: dispatcher: opts: { _args = [keys dispatcher opts]; };
  mod = "SUPER";
  # COS 挂载：桶内只有几 MB，必须开启本地 VFS 缓存，否则每次打开/预览/缩略图
  # 都会重新走一遍公网下行（默认 --vfs-cache-mode off，无任何缓存）。
  cloudMount = ''mkdir -p \"$HOME/cloud\" && rclone mount cos:/main-1318916757 \"$HOME/cloud\" --vfs-cache-mode full --vfs-cache-max-size 512M --vfs-cache-max-age 168h --vfs-write-back 5s --vfs-read-chunk-size 1M --vfs-read-chunk-size-limit 16M --buffer-size 16M --dir-cache-time 1h --attr-timeout 1h --daemon'';
  # 两台都作为可被对方连入的目标；登录进 Hyprland 后自动起服务
  startupRustdesk = ''hl.exec_cmd("rustdesk --server")'';
  workspaceBinds = lib.concatMap (i:
    let key = toString (lib.mod i 10);
    in [
      (bind "SUPER + ${key}" (dsp.focusWorkspace i))
      (bind "SUPER + SHIFT + ${key}" (dsp.moveToWorkspace i))
    ]
  ) (lib.range 1 9);

in
{
  imports = [
    ../../environment/variables.nix
    ../../programs/mako/home.nix
    ../../programs/cliphist/home.nix
    ../../programs/rofi/home.nix
    ../../programs/swayidle/home.nix
    ../../programs/swaylock/home.nix
    # ../../programs/waybar/home.nix
    ../../programs/wpaperd/home.nix
    ../../programs/homeage/home.nix
  ];
  programs = {
    bash = {
      enable = true;
      initExtra = ''
        if [ -z $DISPLAY ] && [ "$(tty)" = "/dev/tty1" ]; then
           start-hyprland
        fi
      '';
    };
  };
  home.pointerCursor = {
    gtk.enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic";
    size = 24;
  };

  # polkit 认证代理：用 Hyprland 官方的 Qt/QML 实现，替代原来的 pantheon-agent-polkit
  # （elementary 的 GTK 代理，观感与 Hyprland 不搭且依赖重）。同一时间只能有一个 agent。
  services.hyprpolkitagent.enable = true;
  # HM 的 wayland 服务默认 WantedBy graphical-session.target，但这个 session 实际只到
  # hyprland-session.target，不改的话 hyprpolkitagent.service 永远起不来
  wayland.systemd.target = "hyprland-session.target";
  systemd.user.targets.hyprland-session.Unit.Wants = [ "xdg-desktop-autostart.target" ];
  gtk = {
    enable = true;
    theme = {
      package = pkgs.catppuccin-gtk.override {
        variant = "latte";
      };
      name = "catppuccin";
    };
    iconTheme = {
      package = pkgs.candy-icons;
      name = "candy-icons";
    };
    cursorTheme = {
      package = pkgs.catppuccin-cursors;
      name = "latteBlue";
    };
    # Original config
    # theme = {
    #   package = nix-colors-lib.gtkThemeFromScheme {
    #     scheme = config.colorScheme;
    #   };
    #   name = config.colorScheme.slug;
    # };
    # iconTheme = {
    #   package = pkgs.numix-icon-theme;
    #   name = "numix";
    # };
    # cursorTheme = {
    #   package = pkgs.vanilla-dmz;
    #   name = "Vanilla-DMZ";
    # };
    gtk2.extraConfig = ''
      gtk-im-module="fcitx"
    '';
    gtk3.extraConfig = {
      gtk-im-module = "fcitx";
    };
    gtk4.extraConfig = {
      gtk-im-module = "fcitx";
    };
  };
  wayland.windowManager.hyprland = {
    enable = true;
    xwayland.enable = true;
    systemd.enable = true;
    package = null;
    portalPackage = null;
    settings = {
      config = {
        input = {
          kb_layout = "us";
          follow_mouse = 1;
          sensitivity = 0;
          touchpad = {
            natural_scroll = true;
          };
        };
      };
      monitor = [
        {
          output = hosts.monitor.left.name;
          mode = "prefered";
          position = hosts.monitor.left.position;
          scale = "auto";
          transform = hosts.monitor.left.transform;
        } 
        {
          output = hosts.monitor.primary.name;
          mode = "prefered";
          position = hosts.monitor.primary.position;
          scale = "auto";
          transform = hosts.monitor.primary.transform;
        }
      ];
      window_rule = [
        # JetBrains IDE 的补全/搜索等弹出窗口，标题形如 `win.<id>`，不能让它们抢走焦点
        {
          name = "jetbrains-tooltips";
          match = {
            class = "^(.*jetbrains.*)$";
            title = "^(win.*)$";
          };
          no_initial_focus = true;
          no_focus = true;
        }
        # JetBrains 拖动标签页时产生的窗口，标题只有一个空白字符
        {
          name = "jetbrains-tab-drag";
          match = {
            class = "^(.*jetbrains.*)$";
            title = "^\\s$";
          };
          no_initial_focus = true;
          no_focus = true;
        }
      ];
      bind = [
        # Basic bind
        (bind "${mod} + T" (dsp.exec "alacritty"))
        (bind "${mod} + Q" dsp.close)
        (bind "${mod} + SHIFT + Q" (dsp.exec "rofi-power"))
        (bind "${mod} + CTRL + Q" (dsp.exec "hyprctl kill"))
        (bind "${mod} + V" (dsp.exec "cliphist list | rofi -dmenu | cliphist decode | wl-copy"))
        (bind "${mod} + F" dsp.fullscreen)
        (bind "${mod} + M" dsp.float)
        (bind "${mod} + R" (dsp.exec "rofi -show run"))
        (bind "${mod} + P" dsp.pseudo)
        # 不依赖托盘图标重启输入法（托盘图标丢失时仍能强制 fcitx5 重新取焦点）
        (bind "${mod} + ALT + F" (dsp.exec "busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 Restart"))

        # App shortcut
        (bind "CTRL + SPACE" (dsp.exec "rofi-launcher"))
        (bind "Print" (dsp.exec "grim -g \\\"$(slurp)\\\" $HOME/Pictures/Screenshots/$(date -Iseconds).png"))
        (bind "SHIFT + Print" (dsp.exec "grim $HOME/Pictures/Screenshots/$(date -Iseconds).png"))
      
        # Group mode
        # "$mainMod, G, togglegroup"
        # "$mainMod, TAB, changegroupactive, b"
        # "$mainMod SHIFT, TAB, changegroupactive, f"

        # Move focus
        (bind "${mod} + left" (dsp.focus "left"))
        (bind "${mod} + right" (dsp.focus "right"))
        (bind "${mod} + up" (dsp.focus "up"))
        (bind "${mod} + down" (dsp.focus "down"))
        (bind "${mod} + H" (dsp.focus "left"))
        (bind "${mod} + J" (dsp.focus "down"))
        (bind "${mod} + K" (dsp.focus "up"))
        (bind "${mod} + L" (dsp.focus "right"))

        # Move window
        (bind "${mod} + SHIFT + left" (dsp.swap "left"))
        (bind "${mod} + SHIFT + right" (dsp.swap "right"))
        (bind "${mod} + SHIFT + up" (dsp.swap "up"))
        (bind "${mod} + SHIFT + down" (dsp.swap "down"))
        (bind "${mod} + SHIFT + H" (dsp.swap "left"))
        (bind "${mod} + SHIFT + J" (dsp.swap "down"))
        (bind "${mod} + SHIFT + K" (dsp.swap "up"))
        (bind "${mod} + SHIFT + L" (dsp.swap "right"))

        # Switch workspaces
        # "$mainMod, 1, workspace, 1"
        # "$mainMod, 2, workspace, 2"
        # "$mainMod, 3, workspace, 3"
        # "$mainMod, 4, workspace, 4"
        # "$mainMod, 5, workspace, 5"
        # "$mainMod, 6, workspace, 6"
        # "$mainMod, 7, workspace, 7"
        # "$mainMod, 8, workspace, 8"
        # "$mainMod, 9, workspace, 9"

        (bind "${mod} + comma" (dsp.focusWorkspace "-1"))
        (bind "${mod} + period" (dsp.focusWorkspace "+1"))
        # "$mainMod, comma, workspace, -1"
        # "$mainMod, period, workspace, +1"

        # Move active window to workspace
        # "$mainMod SHIFT, 1, movetoworkspace, 1"
        # "$mainMod SHIFT, 2, movetoworkspace, 2"
        # "$mainMod SHIFT, 3, movetoworkspace, 3"
        # "$mainMod SHIFT, 4, movetoworkspace, 4"
        # "$mainMod SHIFT, 5, movetoworkspace, 5"
        # "$mainMod SHIFT, 6, movetoworkspace, 6"
        # "$mainMod SHIFT, 7, movetoworkspace, 7"
        # "$mainMod SHIFT, 8, movetoworkspace, 8"
        # "$mainMod SHIFT, 9, movetoworkspace, 9"
        # "$mainMod SHIFT, 0, movetoworkspace, 10"
        (bind "${mod} + SHIFT + comma" (dsp.moveToWorkspace "-1"))
        (bind "${mod} + SHIFT + period" (dsp.moveToWorkspace "+1"))
        # "$mainMod SHIFT, comma, movetoworkspace, -1"
        # "$mainMod SHIFT, period, movetoworkspace, +1"

        # Scroll
        (bind "${mod} + mouse_down" (dsp.focusWorkspace "e+1"))
        (bind "${mod} + mouse_up" (dsp.focusWorkspace "e-1"))
        # "$mainMod, mouse_down, workspace, e+1"
        # "$mainMod, mouse_up, workspace, e-1"

        # Move/resize windows
        (bindOpts "${mod} + mouse:272" dsp.drag { mouse = true; })
        (bindOpts "${mod} + mouse:273" dsp.resize { mouse = true; })
        # "$mainMod, mouse:272, movewindow"
        # "$mainMod, mouse:273, resizewindow"

        # Split ratio
        # "$mainMod, bracketleft, splitratio, -0.1"
        # "$mainMod, bracketright, splitratio, +0.1"
      ] ++ workspaceBinds;


      on = {
        _args = [
          "hyprland.start"
          (lua ''
            function()
              hl.exec_cmd("ashell")
              hl.exec_cmd("swayidle")
              hl.exec_cmd("mako")
              -- fcitx5 注册 StatusNotifierItem 时不重试：若 ashell 的 watcher 还没起，图标就永久丢失。
              -- 最多等 10s，超时也照常启动，避免 watcher 异常时连输入法都没了。
              hl.exec_cmd("bash -c 'for i in {1..50}; do busctl --user list --no-legend --no-pager 2>/dev/null | grep -q StatusNotifierWatcher && break; sleep 0.2; done; exec fcitx5'")
              hl.exec_cmd("udiskie")
              hl.exec_cmd("wl-clipboard-history -t")
              hl.exec_cmd("wl-paste --watch cliphist store")
              hl.exec_cmd("${cloudMount}")
              hl.exec_cmd("nm-applet")
              ${startupRustdesk}
            end'')
        ];
      };

    };
    extraConfig = let
      left_monitor = hosts.monitor.left.name;
      primary_monitor = hosts.monitor.primary.name;
    in ''
      ${hosts.envs}
      -- Hyprland 重建子进程环境时会丢掉 TZDIR，导致 TZ=Asia/Shanghai 无法解析而回退成 UTC
      hl.env("TZDIR", "/etc/zoneinfo")
      hl.workspace_rule({ workspace = "1", monitor = "${left_monitor}", persistent = true })
      hl.workspace_rule({ workspace = "9", monitor = "${left_monitor}", persistent = true })
      hl.workspace_rule({ workspace = "2", monitor = "${primary_monitor}", persistent = true })
      hl.workspace_rule({ workspace = "3", monitor = "${primary_monitor}", persistent = true })
      hl.workspace_rule({ workspace = "4", monitor = "${primary_monitor}", persistent = true })
      hl.workspace_rule({ workspace = "5", monitor = "${primary_monitor}", persistent = true })
      hl.workspace_rule({ workspace = "6", monitor = "${primary_monitor}", persistent = true })
      hl.workspace_rule({ workspace = "7", monitor = "${primary_monitor}", persistent = true })
      hl.workspace_rule({ workspace = "8", monitor = "${primary_monitor}", persistent = true })
    '';
  };
}
