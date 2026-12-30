#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/tests
cargo build --offline --manifest-path .build/tinyasr/Cargo.toml --target-dir "$PWD/.build/target" --release --features c-api
cp vad.onnx .build/tests/
if [[ ! -f .build/tests/sk.tzf ]]; then
    curl -fL --retry 3 -o .build/tests/sk.tzf.gz \
        "https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/pl-cs-sk.tzf.gz"
    gzip -dc .build/tests/sk.tzf.gz >.build/tests/sk.tzf
fi
swiftc -import-objc-header Bridge.h Decoder.swift Session.swift TinyASRModels.swift Tests/main.swift \
    .build/target/release/libtinyasr.a -o .build/tests/check
.build/tests/check "$PWD/.build/tests"
xcodebuild -project TinyVoice.xcodeproj -scheme TinyVoice -configuration Release \
    -destination 'generic/platform=iOS' -derivedDataPath .build/DerivedData CODE_SIGNING_ALLOWED=NO build
