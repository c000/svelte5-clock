{
  description = "svelte5-clock development environment";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
      ...
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      nodejs = pkgs: pkgs.nodejs_24;

      # package-lock.json から node_modules を組み立てる（prettier とそのプラグインを使うため）
      nodeModules =
        pkgs:
        pkgs.importNpmLock.buildNodeModules {
          nodejs = nodejs pkgs;
          npmRoot = pkgs.lib.fileset.toSource {
            root = ./.;
            fileset = pkgs.lib.fileset.unions [
              ./package.json
              ./package-lock.json
            ];
          };
        };

      # .prettierrc を唯一の設定元にし、プラグイン名だけ node_modules 内の絶対パスに置き換える。
      # Nix のチェック環境にはプロジェクトの node_modules がなく、名前では解決できないため
      prettierConfig =
        pkgs:
        let
          rc = pkgs.lib.importJSON ./.prettierrc;
          pluginEntry = {
            prettier-plugin-svelte = "plugin.js";
          };
        in
        (pkgs.formats.json { }).generate "prettierrc.json" (
          rc
          // {
            plugins = map (name: "${nodeModules pkgs}/node_modules/${name}/${pluginEntry.${name}}") rc.plugins;
          }
        );

      treefmtEval = forAllSystems (
        pkgs:
        treefmt-nix.lib.evalModule pkgs {
          projectRootFile = "flake.nix";
          programs.nixfmt.enable = true;
          settings.formatter.prettier = {
            command = "${nodejs pkgs}/bin/node";
            options = [
              "${nodeModules pkgs}/node_modules/prettier/bin/prettier.cjs"
              "--write"
              "--config"
              "${prettierConfig pkgs}"
            ];
            includes = [
              "*.svelte"
              "*.ts"
              "*.js"
              "*.json"
              "*.css"
              "*.html"
              "*.md"
            ];
            excludes = [
              "package-lock.json"
              "static/*"
            ];
          };
        }
      );
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [ (nodejs pkgs) ];
        };
      });

      formatter = forAllSystems (
        pkgs: treefmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper
      );
      checks = forAllSystems (pkgs: {
        formatting = treefmtEval.${pkgs.stdenv.hostPlatform.system}.config.build.check self;
      });
    };
}
