# sing-box-core

Reproducible builds of upstream [SagerNet/sing-box](https://github.com/SagerNet/sing-box)
for LatticeNet nodes. The only difference from the stock release is the build
tag set: the stock binaries omit `with_v2ray_api`, and the Lattice usage
collector reads per-inbound and per-user counters from that API. No source is
patched; every release names the upstream tag it was built from.

Releases are prereleases. A Lattice task or plan that installs one pins the
asset's sha256, so there the release page is a transport and not a trust anchor.
An operator who runs `sb update core` trusts this page: its `SHA256SUMS` comes
from here too, over verified TLS.

## Recipe

From 1.14 on, `build.sh` builds a release. It reads the tags, linker flags and
Go version from the upstream tree and adds one tag:

```
./build.sh 1.14.7 stock out                     # upstream's own linux-amd64 asset
./build.sh 1.14.7 1.14.7-lattice.alpha.3 out    # the same plus with_v2ray_api
```

A release is cut only when both hold:

- the `stock` build has the sha256 of the binary in upstream's
  `sing-box-<version>-linux-amd64.tar.gz`, so the recipe is upstream's;
- two independent machines produce the same sha256 for the Lattice build.

The release notes record the upstream commit, the Go version, the digest and
the size. `alpha.N` in the version is the revision of this recipe, not of
sing-box: `alpha.3` is `build.sh`.

### 1.13 releases (`alpha.2`)

```
git archive --format=tar --prefix=src/ <upstream tag> | tar xf -
cd src
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 GOFLAGS=-mod=mod \
go build -trimpath \
  -tags "with_gvisor,with_quic,with_dhcp,with_wireguard,with_utls,with_acme,with_clash_api,with_tailscale,with_ccm,with_ocm,with_naive_outbound,badlinkname,tfogo_checklinkname0,with_purego,with_v2ray_api" \
  -ldflags "-X 'github.com/sagernet/sing-box/constant.Version=<version>' -s -w -buildid=" \
  -o sing-box ./cmd/sing-box
```

That set is upstream's default minus `with_cloudflared` and `with_usbip`, plus
`with_naive_outbound`, `with_purego` and `with_v2ray_api`. These releases need
Go 1.25: the `badtls` package in sing-box 1.13 links into `crypto/tls`
internals that moved in Go 1.26.

## Updating a node

On a node managed by the `sb` script (lr00rl/sing-box v1.24.3-alpha.7.2 or
alpha.10 and later), `sb update core` installs the newest release here, after
comparing it with `SHA256SUMS` and checking the node's config with it. An older
`sb` downloads the stock release, which refuses a config that has
`experimental.v2ray_api` and takes the node down.

## Layout

Each release carries `sing-box-<version>-linux-amd64.tar.gz` containing
`sing-box-<version>-linux-amd64/sing-box` and `LICENSE`, the same layout the
upstream release uses, plus the bare binary as `.bin` and `SHA256SUMS`.

## License

sing-box is GPL-3.0-or-later; the upstream LICENSE ships inside every tarball.
