# DeepSeek Harness 0.3.0-rc.2，基于 nixpkgs master 的打包脚本。
#
# nixpkgs-unstable 目前还停在 0.2.2-rc.3，而上游已经发布 0.3.0-rc.2。这里先
# 在本地打包新版本，等 nixpkgs 跟进后删掉本文件、把 overlay 去掉即可。
#
# 相比 nixpkgs 原脚本做了两点调整：
#   - 用普通 tarball（fetchFromGitHub 不带 leaveDotGit）取源码，不再拉完整
#     git 仓库；构建需要的 commit 直接写死成 tag 对应的 commit。
#   - 不再生成 .git-commit 标记文件，构建环境直接提供 DSH_CLIENT_COMMIT_HASH。
{
  lib,
  stdenv,
  bubblewrap,
  curl,
  fetchFromGitHub,
  fetchPnpmDeps,
  makeBinaryWrapper,
  nodejs_24,
  pnpm_11,
  pnpmBuildHook,
  pnpmConfigHook,
  runCommand,
  testers,
}:

let
  runtimePath = lib.makeBinPath (
    [ pnpm_11 ] ++ lib.optionals stdenv.hostPlatform.isLinux [ bubblewrap ]
  );

  version = "0.3.0-rc.2";
  # dsh-v0.3.0-rc.2 指向的 commit，等价于 nixpkgs 打包时从 .git 读出的 HEAD。
  sourceCommit = "3c8592f5417a5cb74e52832ac656260f3a3b58ee";
in
stdenv.mkDerivation (finalAttrs: {
  pname = "deepseek-harness";
  inherit version;

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "deepseek-ai";
    repo = "deepseek-harness";
    tag = "dsh-v${finalAttrs.version}";
    hash = "sha256-0c8NkpQYQ64CLh2zvP/I0w2QIeQYqSPijsOxE52qMNI=";
  };

  # internalModules() calls node-addon-require-builtin unconditionally, but
  # its binary scan does not recognize toolchain-built Node
  # (Unsupported/no-getter), breaking every `dsh --profile …` boot. Prefer a
  # plain require under --expose-internals (which the wrapper below passes).
  patches = [
    ./expose-internals-profile-resolution.patch
  ];

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_11;
    fetcherVersion = 4;
    hash = "sha256-oevol6kvPwPsUuzVAzCaDhCf92OFB+hgJVa/0a/0GBg=";
  };

  nativeBuildInputs = [
    nodejs_24
    pnpmConfigHook
    pnpmBuildHook
    pnpm_11
    makeBinaryWrapper
  ];

  preBuild = ''
    export DSH_CLIENT_COMMIT_HASH=${sourceCommit}
    export DSH_CLIENT_BUILD_PROFILE="official";
  '';

  # The root 'build' script runs both 'build:lib' and 'build:web'
  # pnpmBuildHook runs 'pnpm run build' by default
  installPhase = ''
    runHook preInstall

    mkdir -p $out/libexec/dsh
    cp -r . $out/libexec/dsh/

    # Drop dangling symlinks from optional cross-platform packages.
    find $out/libexec/dsh/node_modules/.pnpm -type l ! -exec test -e {} \; -delete

    # Mirror workspace packages to the root node_modules so the loader's bare import() resolves.
    shopt -s nullglob
    store_scopes=("$out/libexec/dsh/node_modules/.pnpm/node_modules/"@*/)
    for scope in "''${store_scopes[@]}"; do
      scope_name=$(basename "$scope")
      mkdir -p "$out/libexec/dsh/node_modules/$scope_name"
      for pkg in "$scope"*; do
        # -n: do not dereference an existing symlink-to-dir
        ln -sfn "../.pnpm/node_modules/$scope_name/$(basename "$pkg")" \
          "$out/libexec/dsh/node_modules/$scope_name/$(basename "$pkg")"
      done
    done

    # --expose-internals is required by the HMR service and the loader's internal module loader
    makeBinaryWrapper ${nodejs_24}/bin/node $out/bin/dsh \
      --prefix PATH : ${runtimePath} \
      --add-flags "--expose-internals $out/libexec/dsh/apps/cli/lib/bin.js"

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    export HOME=$TMPDIR
    $out/bin/dsh --version
  '';

  passthru = {
    tests = {
      version = testers.testVersion { package = finalAttrs.finalPackage; };
      web-boot =
        runCommand "deepseek-harness-web-boot"
          {
            nativeBuildInputs = [
              curl
              finalAttrs.finalPackage
            ];
          }
          ''
            export HOME=$TMPDIR
            dsh --profile web --no-open --port 0 >server.log 2>&1 &
            pid=$!
            trap 'kill $pid 2>/dev/null || true' EXIT
            for i in $(seq 1 30); do
              if launch_url=$(grep -o 'http://127.0.0.1:[0-9]\+/?token=[^[:space:]]*' server.log); then
                break
              fi
              sleep 1
            done
            if [ -z "''${launch_url:-}" ]; then
              echo "dsh web profile failed to print the authenticated launch URL" >&2
              cat server.log >&2
              exit 1
            fi
            echo "✓ Found launch URL on server logs ($launch_url)"
            curl --fail --silent --show-error --location -c cookies.txt "$launch_url" | grep -q '<!doctype html>'
            touch $out
          '';
    };
  };

  meta = {
    description = "AI agent harness with a plugin-based architecture";
    longDescription = ''
      DeepSeek Harness (dsh) is a self-hosted AI agent harness built around a
      plugin architecture — "Everything is a Plugin". It ships a CLI and a web
      UI and is extended through workspace plugins.
    '';
    homepage = "https://github.com/deepseek-ai/deepseek-harness";
    license = lib.licenses.mit;
    mainProgram = "dsh";
    platforms = [
      "aarch64-linux"
      "x86_64-linux"
    ];
    maintainers = with lib.maintainers; [
      Dietr1ch
      tlvince
    ];
  };
})
