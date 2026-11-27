#!/bin/sh
# CHANGELOG から指定バージョンの節を取り出し、導入方法と対応バージョンを足してリリースノートにする。
#   sh tools/release_notes.sh 0.2.0 [CHANGELOG のパス（既定: CHANGELOG.md）]
set -eu
cd "$(dirname "$0")/.."
version="${1:?使い方: sh tools/release_notes.sh <version> [changelog]}"
changelog="${2:-CHANGELOG.md}"
section="$(awk -v v="$version" '
	/^## / { if (found) exit; if ($2 == v) { found = 1; next } }
	found { print }
' "$changelog")"
if [ -z "$(printf '%s' "$section" | tr -d '[:space:]')" ]; then
	echo "$changelog に ## $version の節がありません" >&2
	exit 1
fi
printf '%s\n' "$section" | sed -e '/./,$!d'
cat <<NOTES

## Install

Download \`gd-riichi-mahjong-${version}.zip\` below and extract it into your project. It contains only \`addons/riichi_mahjong/\`. Every script has a \`class_name\`, so there is no plugin to enable.

## Compatibility

Godot 4.2 or later. Tested in CI on 4.2.2, 4.3, 4.4.1, 4.5.2, 4.6.3 and 4.7.2.
NOTES
