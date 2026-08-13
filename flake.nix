#
# flake.nix — geesefs-oci
#
# Thin orchestrator. Every concern lives under ./nix/ and is wired up here.
# See ./nix/default.nix for the per-system aggregator.
#
# Quick references:
#   nix develop                     # dev shell (geesefs + basic tools: ls, df, mount, ...)
#   nix build .#oci-geesefs         # standard image  -> `./result | docker load`
#   nix build .#oci-geesefs-min     # minimal image   (geesefs + fuse3 + cacert)
#   nix build .#oci-geesefs-shell   # standard + busybox/bash for debugging
#   nix run   .#geesefs -- --help   # run the geesefs binary
#   nix flake check                 # nixfmt --check + geesefs --version smoke
#
# Load and run a built image:
#   nix build .#oci-geesefs && ./result | docker load
#   docker run --rm --device /dev/fuse --cap-add SYS_ADMIN geesefs:latest --help
#
{
  description = "geesefs-oci — Nix dev shell and small OCI images bundling GeeseFS (FUSE over S3)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachSystem
      [
        "x86_64-linux"
        "aarch64-linux"
      ]
      (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          lib = nixpkgs.lib;

          aggregator = import ./nix {
            inherit pkgs lib;
            src = ./.;
          };
        in
        {
          inherit (aggregator)
            packages
            devShells
            apps
            checks
            ;
        }
      )
    // {
      overlays.default = import ./nix/overlays.nix { inherit self; };
    };
}
