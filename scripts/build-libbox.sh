#!/usr/bin/env bash
# Build Libbox.xcframework from sing-box v1.12.0 on macOS (needs Xcode + Go 1.23).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

git clone --depth 1 --branch v1.12.0 https://github.com/SagerNet/sing-box.git "$WORK/sing-box"
cd "$WORK/sing-box"

go install github.com/sagernet/gomobile/cmd/gomobile@v0.1.7
go install github.com/sagernet/gomobile/cmd/gobind@v0.1.7
export PATH="$(go env GOPATH)/bin:$PATH"

gomobile init
go run ./cmd/internal/build_libbox -target apple -platform ios

mkdir -p "$ROOT/Frameworks"
rm -rf "$ROOT/Frameworks/Libbox.xcframework"
cp -R Libbox.xcframework "$ROOT/Frameworks/"
echo "Libbox.xcframework -> $ROOT/Frameworks/Libbox.xcframework"