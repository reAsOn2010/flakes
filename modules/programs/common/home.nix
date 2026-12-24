{ config, pkgs, unstable, inputs, ... }:
{
  imports = [
    ../alacritty/home.nix
    ../ashell/home.nix
    ../shell/home.nix
    ../browser/home.nix
    ../keepassxc/home.nix
    ../vim/home.nix
    ../vscode/home.nix
    ../scripts/home.nix
    # ../fish/home.nix
    ../zsh/home.nix
    # ../wps/home.nix
    ../libreoffice/home.nix
    ../mpd/home.nix
    # ../dochat/home.nix
    # ../ranger/home.nix
    # ../vifm/home.nix
    ../wayvnc/home.nix
    ../syncthing/home.nix
    ../fcitx5/home.nix
    ../ai/home.nix
  ];

  home.packages = with pkgs; [
    # common programs
    nemo
    unstable.ueberzugpp
    unstable.yazi
    # rustdesk
    # bitwarden-desktop
    nix-index # nix-locate
    ffmpeg
    dbeaver-bin
    # inputs.dbx.packages.x86_64-linux.dbx-desktop
    kubectl
    kustomize
    kubernetes-helm
    # krita
    # kubeconform
    mongodb-compass
    silver-searcher # ag
    sxiv # image viewer
    at
    fastfetch
    conky
    skopeo
    # release-26.05 的 wechat 仍停在 4.1.1.4，腾讯已拒绝旧版登录（提示“版本过低”）；
    # nixpkgs-unstable 已更新到 4.1.13.29，先用 unstable 的包
    unstable.wechat

    # develop tools
    git-filter-repo
    unstable.pulumi
    unstable.pulumiPackages.pulumi-python
    jetbrains.idea
    temurin-bin-17
    # temurin-bin-21
    jetbrains.pycharm
    jetbrains.goland
    python313
    jetbrains.clion
    gcc
    cmake
    gnumake
    go
    nixpkgs-fmt
    nodejs
    pnpm
    yarn
    mattermost-desktop
    maven
    xarchiver
    protobuf
    protoc-gen-go
    protoc-gen-go-grpc
    grpcurl
    # 3.1.1（上游 2.x 已 EOL）；覆盖在 overlays/default.nix + pkgs/rambox
    rambox
    marktext
    bruno
    opentofu
    terraformer
    terragrunt
    cobang
    wireguard-tools
    openresolv
    dig
    lsof
    autossh
    nix-top
    xdg-user-dirs

    # vnc client
    remmina

    # cloud storage
    rclone

    # bt client
    deluge

    # NUR
    nur.repos.xddxdd.baidupcs-go
    # config.nur.repos.linyinfeng.rimePackages.rime-ice
  ];

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = [ "firefox.desktop" ];
      "text/xml" = [ "firefox.desktop" ];
      "x-scheme-handler/http" = [ "firefox.desktop" ];
      "x-scheme-handler/https" = [ "firefox.desktop" ];
      "x-scheme-handler/about" = [ "firefox.desktop" ];
      "x-scheme-handler/unknown" = [ "firefox.desktop" ];
      # rambox 的 deep link（浏览器登录完成后回调 rambox://...）
      "x-scheme-handler/rambox" = [ "rambox.desktop" ];
      "inode/directory" = [ "nemo.desktop" ];
    };
  };

  homeage = {
    file."idea64.vmoptions" = {
      source = ../../../secrets/yakumo/jetbrains/vmoptions.age;
      copies = [ "${config.xdg.configHome}/JetBrains/IntelliJIdea2025.3/idea64.vmoptions" ];
      mode = "0600";
    };
    file."pycharm64.vmoptions" = {
      source = ../../../secrets/yakumo/jetbrains/vmoptions.age;
      copies = [ "${config.xdg.configHome}/JetBrains/PyCharm2024.1/pycharm64.vmoptions" ];
      mode = "0600";
    };
    file."goland64.vmoptions" = {
      source = ../../../secrets/yakumo/jetbrains/vmoptions.age;
      copies = [ "${config.xdg.configHome}/JetBrains/GoLand2024.1/goland64.vmoptions" ];
      mode = "0600";
    };
    file."clion64.vmoptions" = {
      source = ../../../secrets/yakumo/jetbrains/vmoptions.age;
      copies = [ "${config.xdg.configHome}/JetBrains/CLion2025.3/clion64.vmoptions" ];
      mode = "0600";
    };
  };

}
