{
  description = "Yakumo's NixOS configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/release-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nur.url = "github:nix-community/NUR";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      # inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ashell.url = "github:MalpenZibo/ashell";
    # hypr-contrib.url = "github:hyprwm/contrib";
    # hyprpicker.url = "github:hyprwm/hyprpicker";
    agenix.url = "github:ryantm/agenix";
    homeage.url = "github:jordanisaacs/homeage";
    flake-utils.url = "github:numtide/flake-utils";
    nix-colors.url = "github:misterio77/nix-colors";
    nixneovim.url = "github:nixneovim/nixneovim";
    nix-vscode-extensions.url = "github:nix-community/nix-vscode-extensions";
    update-systemd-resolved.url = "github:jonathanio/update-systemd-resolved";
    # 上游 Samuka007/dsh-nix 已停更；fumoctl 的 fork 带 profile 三方合并
    # （保留 dsh 运行时写进 cordis.patch.yml 的模型/UI 配置）并把插件实体化到
    # profile，避免更新 profile 时丢配置或触发 dsh 的 linked 插件解析路径。
    dsh-nix = {
      url = "github:fumoctl/dsh-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # dbx = {
    #   url = "github:t8y2/dbx";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
  };

  outputs = { self, ... }@inputs:
    let
      user = "yakumo";
    in
    {
      # overlays.default = selfPkgs.overlay;
      nixosConfigurations = (
        # NixOS configurations
        import ./hosts {
          system = "x86_64-linux";
          inherit self inputs user;
        }
      );
    };
}
