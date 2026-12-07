#!/usr/bin/env bash
# Build one upstream sing-box release for linux/amd64 the way upstream builds
# its own "purego" asset, plus the with_v2ray_api tag.
#
#   build.sh <upstream version> <lattice version> <output dir>
#   build.sh 1.14.7 1.14.7-lattice.alpha.3 out
#   build.sh 1.14.7 stock out      # the upstream asset itself, no extra tag
#
# The stock form has to reproduce the binary inside upstream's
# sing-box-<version>-linux-amd64.tar.gz byte for byte. That is the proof that
# the Lattice build differs from it only by the tag and the version string.
# Tags, linker flags and the Go version are read from the upstream tree, so the
# recipe follows upstream from 1.14 on. Needs git and Go.
set -euo pipefail
[ $# -eq 3 ] || { sed -n '2,15p' "$0"; exit 2; }
upstream=$1 version=$2 out=$(mkdir -p "$3" && cd "$3" && pwd)

src=$(mktemp -d)
trap 'rm -rf "$src"' EXIT
git -c advice.detachedHead=false clone -q --depth 1 -b "v$upstream" https://github.com/SagerNet/sing-box.git "$src"
cd "$src"
go_version=$(awk '/go-version:/ {print $2; exit}' .github/workflows/build.yml)
tags="$(cat release/DEFAULT_BUILD_TAGS),with_purego"
if [ "$version" = stock ]; then
  version=$upstream name=sing-box-$upstream-stock-linux-amd64.bin
else
  tags="$tags,with_v2ray_api" name=sing-box-$version-linux-amd64.bin
fi

env -u GOFLAGS GOWORK=off GOTOOLCHAIN="go$go_version" CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
  go build -trimpath -o "$out/$name" -tags "$tags" \
  -ldflags "-X 'github.com/sagernet/sing-box/constant.Version=$version' $(cat release/LDFLAGS) -s -w -buildid=" \
  ./cmd/sing-box

echo "commit $(git rev-parse HEAD)"
echo "go $go_version"
echo "tags $tags"
echo "ldflags $(cat release/LDFLAGS)"
(cd "$out" && { sha256sum "$name" 2>/dev/null || shasum -a 256 "$name"; } && wc -c "$name")
