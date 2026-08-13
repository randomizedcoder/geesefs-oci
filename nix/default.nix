# nix/default.nix
#
# Per-system aggregator. flake.nix imports this once per system and re-exports
# `packages`, `devShells`, `apps`, and `checks`. Every concern lives in its own
# module under ./nix and is wired up here with explicit `import`s.
#
{
  pkgs,
  lib,
  src,
}:

let
  versions = import ./versions.nix { inherit pkgs; };
  containers = import ./containers { inherit pkgs lib versions; };
  devshell = import ./devshell.nix { inherit pkgs lib; };
in
{
  packages = {
    inherit (containers)
      oci-geesefs
      oci-geesefs-min
      oci-geesefs-shell
      ;
    geesefs = versions.geesefs;
    default = versions.geesefs;
  };

  devShells.default = devshell;

  apps = rec {
    geesefs = {
      type = "app";
      program = "${lib.getExe versions.geesefs}";
    };
    default = geesefs;
  };

  checks = {
    # Fail the flake if any nix source is unformatted.
    nixfmt-check = pkgs.runCommand "nixfmt-check" { nativeBuildInputs = [ versions.nixfmt ]; } ''
      nixfmt --check $(find ${src} -name '*.nix')
      touch $out
    '';

    # Cheap sanity check that the packaged geesefs binary actually runs.
    geesefs-smoke = pkgs.runCommand "geesefs-smoke" { nativeBuildInputs = [ versions.geesefs ]; } ''
      geesefs --version
      touch $out
    '';
  };
}
