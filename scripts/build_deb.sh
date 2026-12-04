#!/usr/bin/env bash
# Wraps the Rust Bivouac binary (suite-rs crates/bivouac) into the `bivouac` .deb.
#   scripts/build_deb.sh <bivouac binary> <version> <out dir>
# Same layout as the Python builds (/opt/bivouac/Bivouac + /usr/bin/bivouac), so upgrades replace them in place and
# anything pointing at /opt/bivouac/Bivouac keeps working.
set -euo pipefail
bin=$1 version=$2 out=$3
here=$(cd "$(dirname "$0")/.." && pwd)
id=io.github.quezka.Bivouac
arch=$(dpkg --print-architecture)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
install -Dm755 "$bin" "$stage/opt/bivouac/Bivouac"
mkdir -p "$stage/usr/bin"
ln -s /opt/bivouac/Bivouac "$stage/usr/bin/bivouac"
install -Dm644 "$here/packaging/$id.desktop" "$stage/usr/share/applications/$id.desktop"
install -Dm644 "$here/packaging/$id.metainfo.xml" "$stage/usr/share/metainfo/$id.metainfo.xml"
install -Dm644 "$here/bivouac/assets/icon.svg" "$stage/usr/share/icons/hicolor/scalable/apps/$id.svg"
"$bin" --write-icon "$stage/icon.png"
install -Dm644 "$stage/icon.png" "$stage/usr/share/icons/hicolor/256x256/apps/$id.png"
rm "$stage/icon.png"
mkdir -p "$stage/usr/share/doc/bivouac"
cat > "$stage/usr/share/doc/bivouac/copyright" <<COPY
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: Bivouac
Source: https://github.com/Quezka/bivouac

Files: *
Copyright: $(date +%Y) Quezka <arsdom15@gmail.com>
License: GPL-3.0-or-later
 On Debian systems, the full text of the GNU General Public License version 3
 can be found in /usr/share/common-licenses/GPL-3.
COPY
size=$(du -sk "$stage/opt" "$stage/usr" | awk '{s+=$1} END {print s}')
mkdir -p "$stage/DEBIAN"
cat > "$stage/DEBIAN/control" <<CONTROL
Package: bivouac
Version: $version
Architecture: $arch
Maintainer: Quezka <arsdom15@gmail.com>
Installed-Size: $size
Depends: libc6, libxkbcommon0, libwayland-client0, libvulkan1 | libegl1, libdbus-1-3, poppler-utils
Section: education
Priority: optional
Homepage: https://github.com/Quezka/bivouac
Description: base camp for CTF study
 Bivouac turns competition material into daily practice: chapter recaps,
 spaced-repetition flashcards, a multiple-choice drill, a searchable glossary
 and command cheatsheet. It imports Cybearly "Campo base" manuals.
CONTROL
mkdir -p "$out"
dpkg-deb --root-owner-group -Zxz --build "$stage" "$out/bivouac_${version}_${arch}.deb"
