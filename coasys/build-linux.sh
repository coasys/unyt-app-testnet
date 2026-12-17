#!/usr/bin/env bash
# Internal build only: do not upload packages or run a release workflow.
set -euo pipefail
# linuxdeploy rejects owner-only permissions inside a redistributable AppDir.
# This changes only files created by this build, not the private output directory.
umask 022
cd "$(dirname "$0")/.."
export PATH="$HOME/.cargo/bin:$PATH"
# Cargo.lock requires Rust >=1.94 (sqlx 0.9); do not change the global toolchain.
export RUSTUP_TOOLCHAIN=${UNYT_RUST_TOOLCHAIN:-1.96.1}
export UNYT_JOINING_SERVICE_URL=https://hosting-dev.coasys.app
export UNYT_BOOTSTRAP_URL=http://bootstrap.ad4m.dev:4433
export UNYT_RELAY_URL=http://bootstrap.ad4m.dev:4433
export UNYT_AUTH_SERVER_URL=https://1-0-0-auth.unyt.co
export UNYT_RELEASE_REPO=
export VITE_MIGRATION_SERVICE_URL=
export VITE_VOUCHER_SERVICE_URL=
export CARGO_BUILD_JOBS=${CARGO_BUILD_JOBS:-4}
# Embed the exact release used by AD4M, avoiding toolchain-dependent WASM bytes.
mkdir -p workdir
curl --fail --location --retry 3 https://github.com/unytco/unyt-release/releases/download/v1.0.1/unyt.happ -o workdir/unyt.happ
printf '%s  %s\n' e8a283195718bbad94d746ab31cf9a67d452f593ebb67bd8697c36d9aaf72dcd workdir/unyt.happ | sha256sum --check
# No Holochain CLI / wasm toolchain needed: the exact released hApp is embedded.
git submodule update --init --recursive
yarn install --frozen-lockfile --ignore-scripts --ignore-engines
yarn workspace white-label build
yarn tauri build --bundles deb
# Tauri preserves source-file modes when populating an AppDir. Checkouts made
# under umask 077 therefore fail appimagetool's safety check even with umask 022.
# Only repair that specific FINAL-stage failure, not a missing-library failure.
log="$PWD/target/coasys-appimage-bundle.log"
if ! yarn tauri bundle --bundles appimage -vv > "$log" 2>&1; then
    if ! grep -Eq 'appimagetool: found [0-9]+ ERROR\(S\) in the AppDir' "$log"; then
        tail -60 "$log"
        exit 1
    fi
    appdir="$PWD/target/release/bundle/appimage/Unyt (Coasys test).AppDir"
    plugin="${XDG_CACHE_HOME:-$HOME/.cache}/tauri/linuxdeploy-plugin-appimage.AppImage"
    test -d "$appdir" && test -x "$plugin"
    # This tree contains only staged program/assets/libs, never wallet data.
    chmod -R a+rX "$appdir"
    (cd "$PWD/target/release/bundle/appimage"; "$plugin" --appdir "$appdir")
fi
echo "Internal packages are in target/release/bundle/{deb,appimage}; do not publish."
