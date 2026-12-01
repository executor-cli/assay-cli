#!/usr/bin/env bash
# Run by `executor release` (see releaserc.yml) before the release commit.
set -euo pipefail

if [[ "$#" -ne 1 ]]; then
    echo "Usage: $0 <next version>" >&2
    exit 1
fi
nextVer=$1

# Temp file + mv instead of `sed -i`: BSD and GNU sed disagree on its syntax.
sed -e "s/appVersion = \"[^\"]*\"/appVersion = \"$nextVer\"/" Sources/AssayCLI/AppVersion.swift > Sources/AssayCLI/AppVersion.swift.next
mv -f Sources/AssayCLI/AppVersion.swift.next Sources/AssayCLI/AppVersion.swift

sed -e "s|releases/download/[^/]*/|releases/download/$nextVer/|g" README.md > README.md.next
mv -f README.md.next README.md
