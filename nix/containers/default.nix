# nix/containers/default.nix
#
# The geesefs OCI image catalog. Three variants along one axis — how much
# userland ships alongside the geesefs binary:
#
#   oci-geesefs-min    geesefs + fuse3                      smallest; assumes the
#                                                           target already has
#                                                           coreutils / mount
#   oci-geesefs        geesefs + fuse3 + fuse + coreutils   standard; adds ls, df,
#                      + util-linux                         cat, mount, umount
#   oci-geesefs-shell  standard + busybox + bash            standard + an
#                                                           interactive shell for
#                                                           debugging in the merged
#                                                           container
#
# All three are built on a scratch base via streamLayeredImage. Load any of them
# with:
#
#   nix build .#oci-geesefs && ./result | docker load
#   docker run --rm --device /dev/fuse --cap-add SYS_ADMIN geesefs:latest --help
#
# To merge geesefs into an existing container, use a multi-stage build that
# copies the /nix closure across — see the README ("Add geesefs to an existing
# container").
#
{
  pkgs,
  lib,
  versions,
}:

let
  mkOciImage = import ../lib/mkOciImage.nix { inherit pkgs lib; };

  # Assemble a single /bin tree from a list of packages. streamLayeredImage
  # still lands each store path in its own layer for cache reuse.
  join =
    name: paths:
    pkgs.symlinkJoin {
      name = "geesefs-image-contents-${name}";
      inherit paths;
    };

  minPaths = [
    versions.geesefs
    versions.fuse3
  ];

  standardPaths = minPaths ++ [
    versions.fuse
    versions.coreutils
    versions.util-linux
  ];

  shellPaths = standardPaths ++ [
    versions.busybox
    versions.bashInteractive
  ];
in
{
  oci-geesefs-min = mkOciImage {
    name = "geesefs-min";
    contents = join "min" minPaths;
  };

  oci-geesefs = mkOciImage {
    name = "geesefs";
    contents = join "standard" standardPaths;
  };

  oci-geesefs-shell = mkOciImage {
    name = "geesefs-shell";
    contents = join "shell" shellPaths;
  };
}
