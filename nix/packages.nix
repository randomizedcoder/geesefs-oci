# nix/packages.nix
#
# Package inventory for the developer shell. Goal: everything a contributor
# needs to build/inspect the images and to exercise a real S3 mount is already
# on PATH after `nix develop`.
#
{ pkgs }:

let
  versions = import ./versions.nix { inherit pkgs; };
in
{
  allDevPackages = [
    # The filesystem and its FUSE mount helpers.
    versions.geesefs
    versions.fuse3
    versions.fuse

    # Basic userland (ls, df, cat, mount, umount).
    versions.coreutils
    versions.util-linux

    # S3 / endpoint testing + HTTP plumbing.
    versions.awscli2
    versions.curl
    versions.jq

    # Container image inspection (works without docker).
    versions.skopeo

    # Nix tooling.
    versions.nixfmt
  ];
}
