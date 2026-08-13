# nix/devshell.nix
#
# Developer environment. `nix develop` lands here.
#
# Everything from packages.nix is on PATH (geesefs, fuse tooling, coreutils,
# awscli2, skopeo, ...). A `geesefs-help` function prints the target cheat-sheet
# — the same list as the flake.nix header — and is shown on entry.
#
{ pkgs, lib }:

let
  packages = import ./packages.nix { inherit pkgs; };
in
pkgs.mkShell {
  name = "geesefs-dev";

  packages = packages.allDevPackages;

  shellHook = ''
    geesefs-help() {
      cat <<'EOF'

    geesefs-oci dev shell
    =====================
    Images (build, then `./result | docker load`):
      nix build .#oci-geesefs          Standard image (geesefs + fuse + coreutils + util-linux)
      nix build .#oci-geesefs-min      Minimal image  (geesefs + fuse3 + cacert only)
      nix build .#oci-geesefs-shell    Standard + busybox/bash for debugging

    Run:
      nix run   .#geesefs -- --help    Run the geesefs binary directly

    Inspect a built image without docker:
      ./result | skopeo inspect docker-archive:/dev/stdin

    Nix:
      nix flake check                  nixfmt --check + geesefs --version smoke
      nixfmt **/*.nix                  Format the nix sources

    EOF
    }

    geesefs-help
  '';
}
