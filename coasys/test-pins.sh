#!/usr/bin/env bash
# Fast tests of the exact Rust pin/serialization code without building Tauri.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir "$scratch/src"
cat > "$scratch/Cargo.toml" <<'TOML'
[package]
name = "coasys-unyt-pin-tests"
version = "0.0.0"
edition = "2021"
[dependencies]
serde_json = "1"
yaml_serde = "0.10"
rmp-serde = "1"
TOML
printf '#[path = "%s/src-tauri/src/coasys_testnet.rs"]\nmod coasys_testnet;\n' "$root" > "$scratch/src/lib.rs"
CARGO_TARGET_DIR="$root/target/pin-tests" cargo test --manifest-path "$scratch/Cargo.toml"
