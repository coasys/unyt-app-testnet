# Internal Coasys Unyt test build

**Test credit only. Not a real Unyt account; no public binaries or releases.**
Fork of unytco/unyt-app, based on main 01880b06 (app 1.0.3).

## What changed
- Label `Unyt (Coasys test)`, identifier `org.coasys.unyt-testnet`, binary and
  URL scheme `coasys-unyt-testnet`. Separate user-data directory (Linux:
  `${XDG_DATA_HOME:-~/.local/share}/org.coasys.unyt-testnet/1.0`), no shared
  keystore/database with official Unyt or Unyt Dev. No updater key/release repo.
- Joining service defaults to `https://hosting-dev.coasys.app`.
- Seed `coasys-dev-hf-1`, signer and progenitor public keys pinned in
  `src-tauri/src/coasys_testnet.rs`. Create Network/foreign provisions are refused.
  The DNA still validates proof signatures and key/DNA bindings during genesis.
- Bootstrap AND relay `http://bootstrap.ad4m.dev:4433`. Plaintext relay transport
  is explicitly enabled by existing upstream URL handling; this is test-only.
  The relay is ungated: transport hc-auth registration/approval is disabled,
  but signed DNA membrane membership remains required. Public `/now` auth URL
  is retained as a config value for interoperability, not used to register.
- DNA property map order is preserved as `progenitor_pubkey` then
  `joining_server_signer`, matching AD4M's MessagePack hashing.
- Build downloads checksum-pinned **1.0.1 unyt.happ** (same alliance.dna bytes
  as AD4M); no recompiled/modified integrity zome or new testnet is created.
  Current upstream main's integrity wasm hash matches the 1.0.1 release, but
  exact released hApp pinning also avoids toolchain/coordinator drift.
- GitHub Actions are disabled in this fork to avoid public build artifacts.

## Build/run (Linux x64)
The upstream supported environment is `nix develop`; Nix is absent on miguel.
This fork provides a rustup/yarn fallback without root installs:

```bash
git switch coasys-testnet
git submodule update --init --recursive
# Rust >=1.94 required by lockfile (sqlx 0.9); script uses installed 1.96.1.
# Set UNYT_RUST_TOOLCHAIN to another compatible installed version if necessary.
nice -n 19 chrt -i 0 ionice -c3 bash coasys/build-linux.sh
# Output: target/release/bundle/{deb,appimage}/
# AppImage may be named Unyt_(Coasys_test)-x86_64.AppImage.
# AppImage: chmod +x <file>.AppImage && <file>.AppImage
# Or run unpackaged: target/release/coasys-unyt-testnet
```

Node 22+ and Yarn Classic are required. The script handles appimagetool rejecting
owner-only permissions from a private checkout: it fixes only the staged AppDir
then reruns the final packager, without weakening its permission checks. `pkg-config` must find gtk+-3.0,
webkit2gtk-4.1, javascriptcoregtk-4.1, libsoup-3.0 and openssl; clang, compiler,
linker, curl and patchelf must exist. On miguel these were present. Do not change
the global Rust version or install system packages without Nico's approval.
Do not use `make build`/`yarn build:happ` for this fork: embed the pinned release
with `coasys/build-linux.sh`. Do not run release workflows or upload packages.
`bash coasys/test-pins.sh` tests pin rejection and exact property serialization
without compiling Tauri. `cargo fmt --all -- --check` checks Rust formatting.

The supported build script disables the upstream migration and voucher services.
Do not use the HOT/crypto bridge, voucher/redemption or account-migration UI;
those are outside this isolated payment test. No real funds/real Unyt credentials.

## Join and pay
**Not usable until Marvin implements [the joining adapter](INDEX-CONTRACT.md).**
At investigation time `/v1/info` on hosting-dev returned 404.
1. Launch the separate Coasys test app and create its local device identity.
2. Join via `https://hosting-dev.coasys.app`; enter your email, obtain the fresh
   verification code and complete the challenge. A host-executor registration
   (URL/rates/location/password) is NOT the desktop payer onboarding protocol.
   Marvin last reported email delivery held for Josh/Hex authorization: until
   enabled, the operator must relay dev codes privately from the journal.
3. Service must issue a provision for THIS app's public agent key. Do not import
   a proof generated for an executor/another device. This upstream app has no
   user-facing arbitrary provision-file import; its backend install API takes
   flattened `network_seed`, `properties`, `membrane_proofs`, not the original
   provision JSON. Path C would require extra UI/backend integration.
4. Copy this wallet's public Unyt address from **Settings → Agent** (address copy button; NOT Export Agent Key/keystore backup)
   into the hosted account's hot-wallet/payer setting in WE's hosting flow.
   Request a small top-up/payment proposal from the host (for example 5 test HF).
5. In Unyt open **Transactions**, find the incoming request and click **Commit**,
   or open its detail and choose **Pay Invoice**. Check host and amount first.
   This calls `create_commit_to_proposal`. **Accept** is for incoming money, not
   the payer's approval of a host invoice. **Decline Payment** refuses the invoice.
6. Host must accept/settle the committed payment; AD4M polls automatically.
   Allow roughly 30–60 seconds then check hosted credits increased once.

These are source-confirmed UI labels/calls, not a completed GUI/network test.
No live end-to-end approval has yet been verified with this desktop build.

Build verified on miguel: native Linux x64 executable, Debian package and
AppImage produced. The native release compiled in 14m49s with Rust1.96.1.
No sudo package installs were needed. Rust pin/serialization/identity tests3,
UI joining/signing/join-code tests77, and TypeScript check passed. The binaries
are for internal use on this machine/newer compatible Linux, not a portable
distribution guarantee for older glibc. GUI rendering was not tested.

## Why path A
The provision shape already matches AD4M: `roles.alliance.membrane_proof` and
`roles.alliance.dna_modifiers.{network_seed,properties}`; `network_config` is
optional and missing from current testnet-provision. The app does not apply its
returned transport URLs dynamically, so this fork builds them in. Only the
index joining HTTP adapter is missing; reusing its test signer avoids another
worker, signing-key copy, mail configuration and delegated-verification secret.
Path B's deploy/joining is only deployment scaffolding: its wrangler entry points
to a separate joining-service checkout, not a self-contained worker here.
Path C has no existing provision-import screen and would add more app changes.

[INDEX-CONTRACT.md](INDEX-CONTRACT.md) lists the full endpoint/response/signature
contract including recovery/resend. No secrets belong in this public source fork.

## License and name
Read [LICENSE.md](../LICENSE.md), **FSL-1.1-ALv2** (not Apache today). Its Permitted
Purpose clause explicitly permits internal use/access and noncommercial research;
this private-network integration test with AD4M hosting fits that permission,
provided it is not offered as a competing commercial product/service. Preserve
upstream license/copyright notices and apply the same terms to modifications.
Each version additionally becomes Apache-2.0 on its second publication anniversary.
The separately released unyt-release hApp/DNA assets are under Apache-2.0; this
DOES NOT relicense the desktop source. The FSL grants no trademarks: the internal
label identifies the upstream app's origin, not endorsement or permission to
market/distribute an Unyt-branded competing app. Obtain upstream clearance before
any branding/public rollout. This is a practical license reading, not legal advice.

AI assistance: config changes, membership/serialization guard and these docs were
authored with an OpenClaw coding assistant; no upstream contribution is proposed.
