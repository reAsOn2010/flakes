{ config, pkgs, inputs, ... }:
{
  home.packages = [
    pkgs.keepassxc
  ];
}
