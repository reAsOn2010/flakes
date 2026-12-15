# nixpkgs-unstable 的 deepseek-harness 落后于上游时，用本地脚本覆盖。
# 等 nixpkgs 版本追平后删除本文件、从 overlays/default.nix 移除即可。
final: prev: {
  deepseek-harness = prev.callPackage ../pkgs/deepseek-harness { };
}
