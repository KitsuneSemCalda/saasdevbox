#!/usr/bin/env bash
# Scans the files of the test image with Grype and applies test/image_scan_check.rb.
# Needs the image (see test/Containerfile), a container engine and network access (the
# Grype download and its vulnerability database; the image's package list stays local).
#
# The archive is pinned by version and sha256. The checksum comes from Grype's release
# checksum file, whose sigstore signature was verified once with cosign (identity
# github.com/anchore/grype .github/workflows/release.yaml on refs/heads/main, issuer
# token.actions.githubusercontent.com); see docs/decisions/0007-image-vulnerability-scanner.md.
set -euo pipefail

version=0.122.1
sha256=f1ba7e2917ee1395618de20a98da0aa7c0fb1788927797651047c50502a37538
engine=${CONTAINER_ENGINE:-docker}
image=${SCAN_IMAGE:-vibedevbox-test}
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir "$work/grype" "$work/out"

curl -fsSL -o "$work/grype.tar.gz" "https://github.com/anchore/grype/releases/download/v$version/grype_${version}_linux_amd64.tar.gz"
echo "$sha256  $work/grype.tar.gz" | sha256sum -c - >/dev/null || { echo "image scan: the Grype archive does not match its pinned checksum" >&2; exit 2; }
tar -xzf "$work/grype.tar.gz" -C "$work/grype" --no-same-owner grype
chmod -R a+rX "$work"; chmod a+rwx "$work/out"

# The user of the image is not root; the scanner runs as it, like the tests.
"$engine" run --rm -v "$work/grype:/scan:ro" -v "$work/out:/out" "$image" bash -c '
  export GRYPE_DB_CACHE_DIR=/tmp/grype-db
  /scan/grype dir:/ --exclude "./proc/**" --exclude "./sys/**" --exclude "./dev/**" --exclude "./out/**" --exclude "./scan/**" --exclude "./tmp/**" \
    -o json --file /out/grype.json 2>/out/grype.err' ||
  { tail -n 5 "$work/out/grype.err" >&2; echo "image scan: Grype did not complete" >&2; exit 2; }

ruby "$here/image_scan_check.rb" "$work/out/grype.json" "$here/image_scan_exceptions.txt"
