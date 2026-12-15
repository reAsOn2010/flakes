[
  # rambox: nixpkgs 里还是 2.6.3（2.x 上游已 EOL），这里换成 3.x
  (final: prev: {
    rambox = prev.callPackage ./rambox { };
  })
  # deepseek-harness: 新版本 nixpkgs 尚未收录时本地打包
  (import ./deepseek-harness.nix)
]
