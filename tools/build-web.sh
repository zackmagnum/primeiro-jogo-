#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

version="4.5.1"
archive_prefix="Godot_v${version}-stable"
release_url="https://github.com/godotengine/godot-builds/releases/download/${version}-stable"
cache_root="${NETLIFY_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}}"
toolchain="$cache_root/anime-wave-heroes/godot-${version}"
editor="$toolchain/${archive_prefix}_linux.x86_64"
template="$toolchain/web_nothreads_release.zip"

mkdir -p "$toolchain"
temp_dir="$(mktemp -d)"
trap 'rm -rf "$temp_dir"' EXIT

download() {
  local asset="$1" checksum="$2"
  curl --fail --silent --show-error --location --retry 3 \
    "$release_url/$asset" --output "$temp_dir/$asset"
  printf '%s  %s\n' "$checksum" "$temp_dir/$asset" | sha256sum --check
}

if [[ ! -x "$editor" ]]; then
  editor_archive="${archive_prefix}_linux.x86_64.zip"
  download "$editor_archive" "02ec53d1cc7dbb9cc6355393c61b9ab43d1244751a124f10248a4802830788cd"
  unzip -q "$temp_dir/$editor_archive" -d "$toolchain"
fi

if [[ ! -s "$template" ]]; then
  template_archive="${archive_prefix}_export_templates.tpz"
  download "$template_archive" "1998af37f1387684e2c211cdb483daf492fc64dc6b12096bddcdca25b6910c86"
  unzip -p "$temp_dir/$template_archive" "templates/web_nothreads_release.zip" > "$temp_dir/web_nothreads_release.zip"
  mv "$temp_dir/web_nothreads_release.zip" "$template"
fi

template_dir="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${version}.stable"
mkdir -p "$template_dir" build/web
touch build/.gdignore
install -m 644 "$template" "$template_dir/web_nothreads_release.zip"

"$editor" --headless --editor --import --path .
"$editor" --headless --path . --export-release Web build/web/index.html

for asset in index.html index.js index.wasm index.pck; do
  test -s "build/web/$asset"
done
