{
  description = "helmizer - runs commands then generates kustomization.yaml files for Kubernetes";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        version = builtins.replaceStrings [ "\n" ] [ "" ] (builtins.readFile ./src/VERSION);

        # Go 1.27.5 carries standard library security fixes that nixpkgs does
        # not ship yet. The override turns itself off once nixpkgs catches up.
        go =
          if pkgs.lib.versionAtLeast pkgs.go_1_27.version "1.27.5" then
            pkgs.go_1_27
          else
            pkgs.go_1_27.overrideAttrs (_: {
              version = "1.27.5";
              src = pkgs.fetchurl {
                url = "https://go.dev/dl/go1.27.5.src.tar.gz";
                hash = "sha256-cri6xmlmaxpycG8HA7q/iTbzFhg6/UzcR5rbKlmzR3k=";
              };
            });

        helmizer = (pkgs.buildGo127Module.override { inherit go; }) {
          pname = "helmizer";
          inherit version;
          src = ./.;
          modRoot = "src";
          subPackages = [ "." ];
          vendorHash = "sha256-ASDCrX5DRdazg1EIPvM76PkMYZUM2VgAgnNBW0tClbo=";
          ldflags = [
            "-s"
            "-w"
            "-X main.version=${version}"
          ];

          meta = with pkgs.lib; {
            description = "Generate kustomization.yaml files with optional pre/post command execution";
            homepage = "https://github.com/DaemonDude23/helmizer";
            license = licenses.asl20;
            mainProgram = "helmizer";
          };
        };
      in {
        packages.default = helmizer;

        apps.default = flake-utils.lib.mkApp {
          drv = helmizer;
        };

        devShells.default = pkgs.mkShell {
          packages = [ go pkgs.gopls pkgs.gotools ];
        };
      });
}
