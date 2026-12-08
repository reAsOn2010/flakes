{ config, pkgs, unstable, ... }:
let
  # dsh-nix 用一个 FOD（`fetchSpecs`）在 build 时跑 `pnpm add` 解析 spec 插件，
  # 但那个 derivation 的 nativeBuildInputs 里没有 cacert：nixpkgs 的 stdenv 会把
  # SSL_CERT_FILE 设成 /no-cert-file.crt，pnpm 连 registry.npmjs.org 就会
  # UNABLE_TO_GET_ISSUER_CERT_LOCALLY → ERR_PNPM_META_FETCH_FAIL。
  # 这个插件没有任何运行时依赖，所以直接把 tarball 固定住、解包成目录，
  # 用 `file:` spec 喂给 profile，整个解析过程不再碰网络。
  compactionWeave = pkgs.stdenvNoCC.mkDerivation {
    pname = "dsh-compaction-weave";
    version = "0.8.2";
    src = pkgs.fetchurl {
      url = "https://registry.npmjs.org/dsh-compaction-weave/-/dsh-compaction-weave-0.8.2.tgz";
      hash = "sha256-AxA8qWnnRDOT9CETZUoPjiXqsLyu712QyKICVijmG4k=";
    };
    dontBuild = true;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -rL . "$out"
      runHook postInstall
    '';
  };
in
{
  programs.dsh = {
    enable = true;
    # dsh-nix 自己钉的是 deepseek-harness 0.1.0-rc.5，而 dsh-compaction-weave
    # 声明 engines.dsh = ">=0.2.2-rc.1 <1.0.0-0"；用 nixpkgs-unstable 的
    # 0.2.2-rc.3（有二进制缓存）。profile 工件格式在 0.2.x 未变，仍由下面
    # dsh-nix 的 HM 模块生成。
    package = unstable.deepseek-harness;
    profiles.headless = {
      plugins = [
        "@deepseek-ai/dsh-base"
        "@deepseek-ai/dsh-headless"
      ];
    };
    profiles.web = {
      plugins = [
        "@deepseek-ai/dsh-base"
        "@deepseek-ai/dsh-web-app"
        ("file:" + toString compactionWeave)
      ];
      specsHash = "sha256-vYK2svS4FIdqi2AEpkjggD5RJ3uDjWrYUzMzGwZ77Gc=";
    };
  };
}
