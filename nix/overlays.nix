# nix/overlays.nix
#
# Expose the geesefs binary and the standard OCI image to downstream flakes:
#
#   inputs.geesefs-oci.overlays.default
#
# The `or null` guards keep evaluation from throwing on systems where the
# flake does not build these attrs.
#
{ self }:
final: prev: {
  geesefs = self.packages.${final.system}.geesefs or null;
  geesefs-oci-image = self.packages.${final.system}.oci-geesefs or null;
}
