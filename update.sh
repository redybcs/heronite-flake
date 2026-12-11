#!/usr/bin/env bash
# Point sources.json at Heronite's latest release AppImage.
# Needs: curl, jq, python3. On NixOS: nix-shell -p curl jq python3 --run ./update.sh
set -euo pipefail
cd "$(dirname "$0")"

auth=()
[ -n "${GITHUB_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
release=$(curl -fsSL "${auth[@]}" https://api.github.com/repos/RafaelGoulartB/Heronite/releases/latest)

tag=$(jq -r '.tag_name' <<<"$release")
asset=$(jq -c '.assets[] | select(.name == "Heronite-x86_64.AppImage")' <<<"$release")
[ -n "$asset" ] || { echo "No Heronite-x86_64.AppImage in release $tag" >&2; exit 1; }

url=$(jq -r '.browser_download_url' <<<"$asset")
digest=$(jq -r '.digest // empty' <<<"$asset")   # "sha256:<hex>"
[ -n "$digest" ] || { echo "Release $tag has no asset digest" >&2; exit 1; }

hash=$(python3 -c "import base64,sys;print('sha256-'+base64.b64encode(bytes.fromhex(sys.argv[1])).decode())" "${digest#sha256:}")

jq -n --arg v "${tag#v}" --arg u "$url" --arg h "$hash" \
  '{version: $v, url: $u, hash: $h}' > sources.json
echo "sources.json -> ${tag#v}"
