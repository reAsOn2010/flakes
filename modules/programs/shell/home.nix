{ config, pkgs, user, ... }:
{
  programs.autojump.enable = true;
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
  programs.git = {
    enable = true;
    settings = {
      user.name = "${user}";
      user.email = "the.reason.sake@gmail.com";
      core.editor = "vim";
      safe.directory = "/home/${user}/flakes";
    };
    signing = {
      signByDefault = true;
      key = "BCD10903364F5EFC";
    };
  };
  programs.tmux = {
    enable = true;
    shell = "${pkgs.zsh}/bin/zsh";
    extraConfig = ''
      set -g mouse on
      set -g default-terminal "tmux-256color"
      set -ag terminal-overrides ",xterm-256color:RGB"
    '';
  };
  programs.zellij = {
    enable = true;
  };
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        WarnWeakCrypto = "no-pq-kex";
      };
      "github.com" = {
        hostname = "ssh.github.com";
        port = 443;
        user = "git";
      };
    };
  };
  services.gpg-agent = {
    enable = true;
    defaultCacheTtl = 7200;
    defaultCacheTtlSsh = 7200;
    maxCacheTtl = 86400;
    maxCacheTtlSsh = 86400;
    pinentry = {
      # 走 rofi 输入密码，跟随 config.rasi 的主题（原来是 pinentry-qt，无主题、观感很丑）
      package = pkgs.pinentry-rofi;
    };
  };
  programs.gpg.enable = true;
}
