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
base64 = "0.22"
json-patch = "3"
minisign-verify = "0.2"
TOML
printf '#[path = "%s/src-tauri/src/coasys_testnet.rs"]\nmod coasys_testnet;\n' "$root" > "$scratch/src/lib.rs"
printf '#[path = "%s/src-tauri/build/identity.rs"]\nmod build_identity;\n' "$root" >> "$scratch/src/lib.rs"
printf 'const CONFIG: &str = include_str!("%s/src-tauri/tauri.conf.json");\n' "$root" >> "$scratch/src/lib.rs"
cat >> "$scratch/src/lib.rs" <<'RUST'
#[test]
fn isolated_identity_and_network_build_defaults() {
    let id = build_identity::resolve(CONFIG, None);
    assert_eq!(id.identifier_dir, "org.coasys.unyt-testnet");
    assert_eq!(id.app_id_prefix, "coasys-unyt-testnet");
    assert_eq!(id.deep_link_scheme, "coasys-unyt-testnet");
    assert!(id.updater_pubkey.is_empty());
    let constants = build_identity::consts_rs(CONFIG,
        |_| Err(std::env::VarError::NotPresent), "0.7.1");
    for value in ["https://hosting-dev.coasys.app", "http://bootstrap.ad4m.dev:4433",
        "https://1-0-0-auth.unyt.co", "RELEASE_REPO: Option<&str> = None"] {
        assert!(constants.contains(value), "missing {value}");
    }
}
RUST
CARGO_TARGET_DIR="$root/target/pin-tests" cargo test --manifest-path "$scratch/Cargo.toml"
