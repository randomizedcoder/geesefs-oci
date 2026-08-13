# nix/versions.nix
#
# Pinned tool set for the geesefs-oci flake.
#
# Single source of truth — the dev shell, the container images, and the checks
# all read their package attrs from here so they can never drift. Unlike a
# from-source project, everything here is a plain passthrough to nixpkgs
# (geesefs is already packaged upstream as `pkgs.geesefs`), so there are no
# `overrideAttrs` version pins — the nixpkgs input (see flake.lock) is the pin.
#
{ pkgs }:

{
  # The star of the show: the FUSE-over-S3 filesystem itself.
  # nixpkgs attr `geesefs` (buildGoModule, meta.mainProgram = "geesefs").
  geesefs = pkgs.geesefs;

  # FUSE userspace mount helpers. geesefs shells out to `fusermount3`
  # (fuse3) at mount time; `fusermount` (fuse 2.x) is kept for hosts/tools
  # that still expect the v2 helper.
  fuse3 = pkgs.fuse3;
  fuse = pkgs.fuse;

  # Basic userland shipped in the standard image and available in the shell:
  #   coreutils  -> ls, df, cat, mkdir, ...
  #   util-linux -> mount, umount
  coreutils = pkgs.coreutils;
  util-linux = pkgs.util-linux;

  # Interactive extras for the debug image only.
  busybox = pkgs.busybox;
  bashInteractive = pkgs.bashInteractive;

  # TLS trust roots for HTTPS to the S3 endpoint.
  cacert = pkgs.cacert;

  # Dev-shell / tooling extras.
  awscli2 = pkgs.awscli2; # exercise real S3 / S3-compatible endpoints
  skopeo = pkgs.skopeo; # inspect the built images without docker
  curl = pkgs.curl;
  jq = pkgs.jq;

  # Nix formatting (checked by `nix flake check`).
  nixfmt = pkgs.nixfmt-rfc-style or pkgs.nixfmt;
}
