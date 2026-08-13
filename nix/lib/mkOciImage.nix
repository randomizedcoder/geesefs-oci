# nix/lib/mkOciImage.nix
#
# Reusable OCI image factory for geesefs-oci. Wraps
# `pkgs.dockerTools.streamLayeredImage` with our standard layout.
#
# Conventions:
#   - Scratch base: the image contains only what the caller passes in `contents`
#     (a symlinkJoin of packages) plus the CA trust bundle. `streamLayeredImage`
#     auto-layers by store path, so shared dependencies dedupe across variants.
#   - All binaries land on PATH under /bin (from the joined package tree).
#   - Loaded via `./result | docker load` — nothing large is kept in the store.
#   - Runs as root (no `User`): mounting FUSE inside a container needs root plus
#     `--device /dev/fuse --cap-add SYS_ADMIN`.
#
{ pkgs, lib }:

{
  name,
  tag ? "latest",
  contents, # derivation (usually a symlinkJoin) providing /bin/*
  entrypoint ? "/bin/geesefs",
  env ? [ ],
}:

pkgs.dockerTools.streamLayeredImage {
  inherit name tag;

  contents = [
    contents
    # CA trust bundle. The image is otherwise scratch, so without this any
    # HTTPS call to the S3 endpoint fails with "x509: certificate signed by
    # unknown authority". Installs the bundle at the standard paths, including
    # /etc/ssl/certs/ca-certificates.crt.
    pkgs.dockerTools.caCertificates
  ];

  config = {
    Entrypoint = [ entrypoint ];
    # PATH matters: geesefs execs `fusermount3` by name at mount time.
    # SSL_CERT_FILE points TLS explicitly at the bundle above (belt and
    # suspenders alongside the standard /etc/ssl/certs path).
    Env = [
      "PATH=/bin"
      "SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt"
    ]
    ++ env;
  };
}
