#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/tests
cargo build --offline --manifest-path .build/tinyasr/Cargo.toml --target-dir "$PWD/.build/target" --release --features c-api
cp en.tzf hr.tzf vad.onnx .build/tests/
swiftc -import-objc-header Bridge.h Decoder.swift Session.swift Tests/main.swift \
    .build/target/release/libtinyasr.a -o .build/tests/check
.build/tests/check
xcodebuild -project TinyVoice.xcodeproj -scheme TinyVoice -configuration Release \
    -destination 'generic/platform=iOS' -derivedDataPath .build/DerivedData CODE_SIGNING_ALLOWED=NO build
