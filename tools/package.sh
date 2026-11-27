#!/bin/sh
# Asset Store にアップロードする ZIP を作る。
# .gitattributes の export-ignore により addons/ だけが入る。コミット済みの内容から作るので、先にコミットすること。
#   sh tools/package.sh [ref]   (既定: HEAD)
set -eu
cd "$(dirname "$0")/.."
ref="${1:-HEAD}"
# バージョンは対象 ref 時点の CHANGELOG.md の先頭の節から取る
version="$(git show "$ref:CHANGELOG.md" | sed -n 's/^## \([0-9][0-9.]*\).*/\1/p' | head -n 1)"
mkdir -p dist
out="dist/gd-riichi-mahjong-${version}.zip"
git archive --format=zip -o "$out" "$ref"
echo "$out"
unzip -l "$out"
