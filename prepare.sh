#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
revision=c2e03f26442ab2e4b9e14c3919a85eede2f86d84
src="$PWD/.build/tinyasr"
mkdir -p .build
if [[ ! -d "$src/.git" ]]; then
    git init -q "$src"
    git -C "$src" remote add origin https://github.com/dkaraush/tinyasr.git
    git -C "$src" config remote.origin.promisor true
    git -C "$src" config remote.origin.partialclonefilter blob:none
    git -C "$src" sparse-checkout init --no-cone
    git -C "$src" sparse-checkout set --no-cone /src/ /include/ /Cargo.toml /LICENSE /models/en-es-it-pt.tzf.gz /models/bg-sr-hr-bs-sl-mk.tzf.gz /models/silero_vad.onnx.gz
fi
if ! git -C "$src" cat-file -e "$revision^{commit}" 2>/dev/null; then
    git -C "$src" fetch --depth=1 --filter=blob:none origin "$revision"
fi
git -C "$src" checkout --detach "$revision"
git -C "$src" diff --exit-code HEAD -- src include Cargo.toml models
cargo build --offline --manifest-path "$src/Cargo.toml" --release --features c-api --target aarch64-apple-ios --target-dir "$PWD/.build/target"
cp .build/target/aarch64-apple-ios/release/libtinyasr.a .
cp "$src/include/tinyasr.h" Bridge.h
gzip -dc "$src/models/en-es-it-pt.tzf.gz" >en.tzf
gzip -dc "$src/models/bg-sr-hr-bs-sl-mk.tzf.gz" >hr.tzf
gzip -dc "$src/models/silero_vad.onnx.gz" >vad.onnx
