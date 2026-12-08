{ config, pkgs, unstable, ... }:
let
  # ── 插件打包 ────────────────────────────────────────────────────────────────
  #
  # dsh-nix 用一个 FOD（`fetchSpecs`）在 build 时跑 `pnpm add` 解析 spec 插件，
  # 但那个 derivation 的 nativeBuildInputs 里没有 cacert：nixpkgs 的 stdenv 会把
  # SSL_CERT_FILE 设成 /no-cert-file.crt，pnpm 连 registry.npmjs.org / github.com
  # 就会 UNABLE_TO_GET_ISSUER_CERT_LOCALLY。这些插件都没有运行时依赖，所以把
  # 源码固定住、解包成目录，用 `file:` spec 喂给 profile，解析过程不再联网。
  # compactionWeaveVersion = "0.8.5";
  # compactionWeaveHash = "sha256-zf0RT/dXfl2uD0Bzlw/KhLKrldYf9kenq+GkE3a4fmw=";
  compactionWeave = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "dsh-compaction-weave";
    version = "0.8.5";
    src = pkgs.fetchurl {
      # 名字必须保留 .tgz 后缀，stdenv 靠它选择解包器。
      name = "dsh-compaction-weave-${version}.tgz";
      url = "https://github.com/NightFrost42/dsh-compaction-weave/releases/download/v${version}/dsh-compaction-weave-${version}.tgz";
      # url = "https://registry.npmjs.org/dsh-compaction-weave/-/dsh-compaction-weave-${version}.tgz";
      hash = "sha256-zf0RT/dXfl2uD0Bzlw/KhLKrldYf9kenq+GkE3a4fmw=";
    };
    dontBuild = true;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -rL . "$out"
      runHook postInstall
    '';
  };

  # 同理：这个插件仓库里直接带预构建的 lib/，没有 dependencies，所以固定住
  # 仓库并用 `file:` spec 喂进去即可，不必让 pnpm 去 github.com 上 clone
  # （沙箱里同样会 SSL 校验失败）。
  balanceWhale = pkgs.fetchFromGitHub {
    owner = "MeteorNOX";
    repo = "DeepSeek-Balance-Whale-Widget";
    rev = "5247dd6813d6e4430728f39ccc63d43cda046022";
    hash = "sha256-sbO0dRDNoieBZlXnj5vahAdLpUv/Tm40dTo9+MmNBEA=";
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
        ("file:" + toString balanceWhale)
      ];
      # 注意：这个 FOD 的输出路径只由 outputHash + name 决定，与 specs 内容无关。
      # 改了 plugins 里的 spec 就必须清空这里重新发现哈希（否则 Nix 会直接复用
      # 上一次的解析结果：本次就因此静默留下了一个名为 "null" 的不存在层）。
      specsHash = "sha256-I9dJZ+xxu9VDsZW9PlkLU+fUihDCSV8VBX8A3PlyEe8=";
    };
  };

  # 常驻 web UI。默认监听就是 127.0.0.1:3080，这里显式写死端口：dsh 的
  # 登录 cookie 绑定 host:port（authority），端口每次变会让已签发的 cookie 失效。
  systemd.user.services.dsh-web = {
    Unit = {
      Description = "DeepSeek Harness web UI";
      After = [ "network.target" ];
    };
    Service = {
      ExecStart = "${config.programs.dsh.package}/bin/dsh --profile web --no-open --host 127.0.0.1 --port 3080";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
