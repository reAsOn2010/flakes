{ config, pkgs, ... }:
let
  # dsh-nix 的模块把插件分成 in-box / pnpm spec / Nix 包三类。Nix 包只有在
  # 自身带 packageName/packagePath 时才会被识别成插件（否则它无法在 eval 期
  # 读 package.json，只能按普通依赖处理）。这两个属性放在 passthru 里即可。
  asPlugin = packageName: drv: drv.overrideAttrs (old: {
    passthru = (old.passthru or { }) // {
      inherit packageName;
      packagePath = drv;
    };
  });

  # 插件直接作为 Nix 包交给 dsh-nix 的模块，链接进 profile 的 node_modules
  # （activation 时再实体化）。不再写成 `file:` spec：那样 dsh-nix 会额外跑一个
  # 联网的 pnpm 解析 FOD，还需要手工维护 specsHash；现在解析过程完全离线、可复现。
  compactionWeave = asPlugin "dsh-compaction-weave" (pkgs.stdenvNoCC.mkDerivation rec {
    pname = "dsh-compaction-weave";
    version = "0.8.26";
    src = pkgs.fetchurl {
      # 名字必须保留 .tgz 后缀，stdenv 靠它选择解包器。
      name = "dsh-compaction-weave-${version}.tgz";
      url = "https://github.com/NightFrost42/dsh-compaction-weave/releases/download/v${version}/dsh-compaction-weave-${version}.tgz";
      hash = "sha256-PDJ7KCt29r8fNbytf5Sgd3WRlnupNjDcutG8c3qX8rw=";
    };
    dontBuild = true;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -rL . "$out"
      runHook postInstall
    '';
  });

  # 这个插件仓库里自带预构建的 lib/，没有依赖，固定到发布 tag 即可。
  balanceWhale = asPlugin "dsh-whale-widget" (pkgs.fetchFromGitHub {
    owner = "MeteorNOX";
    repo = "DeepSeek-Balance-Whale-Widget";
    tag = "v0.4.3";
    hash = "sha256-TNfXvFa7QbrkY7BY5PfU7ANKCFfoUAGhF3ElgcU2DlM=";
  });

  # 长期记忆插件，从 npm 发布包拉取（包内自带预构建 lib/，无运行时依赖）。
  cognitionEngine = asPlugin "dsh-cognition-engine" (pkgs.stdenvNoCC.mkDerivation rec {
    pname = "dsh-cognition-engine";
    version = "0.16.68";
    src = pkgs.fetchurl {
      name = "dsh-cognition-engine-${version}.tgz";
      url = "https://registry.npmjs.org/dsh-cognition-engine/-/dsh-cognition-engine-${version}.tgz";
      hash = "sha256-KgI1TTdE7qI4hX85AF2i59qlY3OV+wA9S1CwJQmQ1Z0=";
    };
    dontBuild = true;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -rL . "$out"
      runHook postInstall
    '';
  });
in
{
  programs.dsh = {
    enable = true;
    # nixpkgs-unstable 还停在 0.2.2-rc.3；0.3.0-rc.4 由 overlays/deepseek-harness.nix
    # 打包。等 nixpkgs 跟进后可改回 unstable.deepseek-harness。
    package = pkgs.deepseek-harness;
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
        compactionWeave
        balanceWhale
        cognitionEngine
      ];
      # 模型/UI 配置由 dsh 运行时写进 ~/.dsh/profiles/web/cordis.patch.yml；
      # dsh-nix 的 activation 会做三方合并，更新 profile 时不会覆盖这些条目。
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
