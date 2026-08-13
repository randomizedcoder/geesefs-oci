# geesefs-oci

A Nix flake that provides a developer shell and builds **small OCI container
images** bundling [GeeseFS](https://github.com/yandex-cloud/geesefs) — a
high-performance FUSE filesystem for mounting S3-compatible object storage.

The images are designed both to run standalone and to be **merged into an
existing container** so that a workload can mount remote S3 buckets from inside
its own container.

Upstream references:

- GeeseFS: <https://github.com/yandex-cloud/geesefs>
- nixpkgs package: <https://github.com/NixOS/nixpkgs/blob/nixos-unstable/pkgs/by-name/ge/geesefs/package.nix>

## What this repo produces

| Output | Contents | Use |
| --- | --- | --- |
| `nix develop` shell | geesefs, fuse3/fuse, coreutils, util-linux, awscli2, skopeo, jq, curl | Local development and testing |
| `.#oci-geesefs` (`geesefs:latest`) | geesefs + fuse3 + fuse + coreutils + util-linux + CA certs | **Standard** image — includes `ls`, `df`, `mount`, `umount` |
| `.#oci-geesefs-min` (`geesefs-min:latest`) | geesefs + fuse3 + CA certs | **Minimal** — assumes the target already has coreutils/mount |
| `.#oci-geesefs-shell` (`geesefs-shell:latest`) | standard + busybox + bash | **Debug** — an interactive shell in the merged container |

All images are built on a scratch base with
`dockerTools.streamLayeredImage`, so they carry only their Nix dependency
closure and layer-dedupe across variants.

## Viewing / loading a built image

`nix build .#oci-geesefs` produces a `result` symlink, but — because these use
`streamLayeredImage` — **`result` is an executable script, not a directory or a
tarball.** Running it *streams* the image tar to stdout; nothing large is stored
on disk. So don't `ls result/` (it isn't a directory) — run it and pipe it:

```sh
# Load it into Docker (the usual path):
./result | docker load
docker images | grep geesefs             # geesefs-min:latest now shows up

# Inspect metadata / layers / size without Docker:
./result | skopeo inspect docker-archive:/dev/stdin

# Materialize a real tarball if you want a file to poke at:
./result > geesefs.tar
tar -tf geesefs.tar | head               # list the manifest + layer tars

# Browse the image filesystem after loading (the min image has no `ls`;
# use the standard image to look around):
docker run --rm --entrypoint /bin/ls geesefs:latest /bin
```

## Dev shell

```sh
nix develop
```

Everything is on `PATH` (`geesefs`, `fusermount3`, `ls`, `df`, `mount`,
`aws`, `skopeo`, …). Run `geesefs-help` for the target cheat-sheet.

## Build and run an image standalone

```sh
nix build .#oci-geesefs
./result | docker load          # loads geesefs:latest

# Mount an S3 bucket. FUSE inside a container needs /dev/fuse + SYS_ADMIN.
docker run --rm \
  --device /dev/fuse --cap-add SYS_ADMIN \
  -e AWS_ACCESS_KEY_ID=... -e AWS_SECRET_ACCESS_KEY=... \
  geesefs:latest \
  --endpoint https://s3.example.com \
  my-bucket /mnt
```

The entrypoint is `/bin/geesefs`; arguments after the image name are passed
straight to it (`geesefs --help` lists all mount options).

Inspect a built image without docker:

```sh
./result | skopeo inspect docker-archive:/dev/stdin
```

## Add geesefs to an existing container

Because Nix images carry their full dependency closure under `/nix/store`, the
reliable way to graft geesefs into another image is a multi-stage build that
copies the closure across:

```dockerfile
# 1. Load the geesefs image first:  nix build .#oci-geesefs && ./result | docker load
FROM geesefs:latest AS geesefs

FROM your-existing-image
# Bring the Nix closure (glibc, libfuse, geesefs, ...) with it.
COPY --from=geesefs /nix /nix
# Put the binaries the workload calls onto PATH.
COPY --from=geesefs /bin/geesefs /bin/fusermount3 /usr/local/bin/
```

> **Why copy `/nix`?** The `geesefs` binary is pure-Go and copies cleanly on its
> own, but `fusermount3` is dynamically linked against glibc/libfuse from
> `/nix/store`. Copying only the binaries without `/nix` will fail at runtime
> with a missing-loader/shared-library error — unless the base image already
> provides its own `fusermount3`, in which case copying `geesefs` alone is
> enough.

Once merged, mount from inside the container exactly as above (the container
still needs `--device /dev/fuse --cap-add SYS_ADMIN` at `docker run` time).

## Runtime requirements

- `/dev/fuse` available in the container (`--device /dev/fuse`).
- `CAP_SYS_ADMIN` (`--cap-add SYS_ADMIN`, or `--privileged`).
- S3 credentials / endpoint via the usual env vars (`AWS_ACCESS_KEY_ID`,
  `AWS_SECRET_ACCESS_KEY`, and `--endpoint` for non-AWS S3-compatible stores).
- TLS trust roots are already bundled in every image.

## Checks

```sh
nix flake check
```

Runs `nixfmt --check` over the Nix sources and a smoke test that the packaged
`geesefs` binary executes.
