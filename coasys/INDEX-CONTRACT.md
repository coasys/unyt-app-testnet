# hosting-dev joining API adapter for this desktop fork

Chosen path A: the dev index itself implements the joining-service protocol.
The desktop is built with base URL `https://hosting-dev.coasys.app` (NO `/v1`
suffix; the app appends it). Do not implement different `/unyt/email/*` endpoints:
the existing app does not call them. No upstream public joining service or partner
API key is needed in **test-signer mode**. Reuse index#6's testnet provision signer.

## Required endpoints (JSON; CORS for Tauri origins; rate limits and OPTIONS)

- `GET /v1/info`: `{"happ":{"id":"coasys-dev-hf-1","name":"Coasys test"},"auth_methods":["email_code"],"roles":{"alliance":{"dna_hash":"uhC0kSOFiqDQVUnyp5S1p9jp0ht9jrMlht-UgGCHrvMTBfpiHWo_C","dna_modifiers":{"network_seed":"coasys-dev-hf-1","properties":{"progenitor_pubkey":"uhCAkRaI6Ncw-eT3g2egvADdzC2DYELcuJmdKN2nIqgR_MVVPXFib","joining_server_signer":"uhCAkNQsJqZDDNbrMkH9iCWDzLIwvK541Oxd1h1tBvoMcGLO4afgy"}}}},"network_config":{"bootstrap_url":"http://bootstrap.ad4m.dev:4433","relay_url":"http://bootstrap.ad4m.dev:4433","auth_server_url":"https://1-0-0-auth.unyt.co"}}`.
  Also `GET /v1/info/coasys-dev-hf-1` returning the same document; unknown scope -> 400 `unknown_network`. No proofs in public info. `network_name` optional.
- `POST /v1/join`: `{agent_key,claims:{email},timestamp?,signature?,network?}`.
  The app signs a join only when info offers `didit_with_email`; for plain
  `email_code` it sends `{agent_key,claims:{email}}` with neither field. The index
  accepts that unsigned body on a valid agent key (the email code proves the
  address; provision admits only that key). A body with only one of the two, or a
  bad signature, is rejected (400/403). `TESTNET_REQUIRE_SIGNED_JOIN=1` on the
  index refuses unsigned joins. When signed: validate Holochain agent key; verify
  ed25519 signature over UTF-8
  `join:${timestamp}:${claims.email}` with timestamp within 5 minutes. Signature
  is padded standard base64, timestamp RFC3339/ISO8601. The raw ed25519 public key
  is bytes 3..35 (32 bytes) inside the 39-byte decoded `uhCAk...` key.
  Create opaque unguessable session bound to key+email+network, email a code.
  Return 201 `{session,status:"pending",challenges:[{id,type:"email_code",description:"Check your email",expires_at,metadata:{resend_available_at}}],poll_interval_ms:2000}`.
  Allow existing VERIFIED-email accounts but REQUIRE a fresh code proving control;
  never trust `claims.email` or an existing verification timestamp alone.
  Ready existing key -> 409 error code `agent_already_joined`.
- `POST /v1/join/:session/verify`: `{challenge_id,response:"123456"}`.
  Correct fresh single-use code -> 200 `{status:"ready"}`; otherwise structured
  error. Keep agent key immutable. Generate/cache a provision for that key using
  the existing test-signer implementation. Attempts capped, expiry enforced.
- `GET /v1/join/:session/status`: `{session,status:"pending"|"ready"|"rejected",challenges?,reason?,poll_interval_ms?}`.
- `GET /v1/join/:session/provision`: ready sessions only. Return exactly the
  AD4M `testnet-provision` JSON `roles.alliance.{membrane_proof,dna_modifiers}`,
  optionally plus `network_config` as above. Proof = standard-base64 raw named
  MessagePack MembraneProofEnvelope, signed for THIS agent and THIS DNA hash.
  Never regenerate the network/progenitor, never omit the two properties.
  `linker_urls` and `happ_bundle_url` can be omitted: desktop embeds its hApp.
- `POST /v1/join/:session/resend`: `{challenge_id}` ->
  `{status:"pending",challenges:[...],poll_interval_ms:2000}`; rotate code,
  enforce resend cooldown, expiry and per-IP/email/key throttles.
- `POST /v1/reconnect`: `{agent_key,timestamp,signature,network?}`;
  signature is over ONLY timestamp UTF-8, NOT join/resume prefixes.
  Ready key -> `{session}`. Unknown key -> 404 `agent_not_joined`.
  Verify freshness/signature before revealing a session.
- `POST /v1/join/resume`: `{agent_key,timestamp,signature,network?}`;
  signature UTF-8 `resume:${timestamp}`. Pending session -> same shape as join
  (status pending/rejected); ready -> 409 `agent_already_joined` so desktop
  reconnects; no join -> 404 `agent_not_joined`.

Errors: `{error:{code,message,details?}}`; use 400/403/404/409/429 appropriately.
See app `ui/white-label/src/services/client/joining-service.ts` for exact types,
`components/runtime/joining-view.ts:_resumeOnce` for recovery decisions, and
`src-tauri/src/joining/mod.rs:SigningPurpose::payload` for signature payloads.
Sessions are bearer capabilities: no logs, no predictable IDs, no cross-key
provision access. New join/proof needs expiry within DNA's 72-hour validation
window; refreshing a proof must keep all DNA modifiers byte-identical.

## Important transport and serialization constraints
The desktop deliberately does NOT register its key with public hc-auth: the AD4M
relay is ungated, while DNA membrane membership remains signed. Do not advertise
`hc_auth_approval` or require public Unyt approval.

The app currently ignores returned `network_config` for conductor transport;
build-time defaults/runtime env configure it BEFORE joining. URLs in info alone
are NOT enough. The fork pins the seed, signer and progenitor at install time.

AD4M creates MessagePack DNA properties in order **progenitor_pubkey, then
joining_server_signer**. The fork preserves that order; alphabetical JSON-map
serialization would otherwise produce a different DNA hash and reject the proof.
The index should reuse AD4M's provision generator, not invent its own hashing.

## Current blocker
Live `GET https://hosting-dev.coasys.app/v1/info` returned HTTP 404 on 2026-12-17.
Until these endpoints land, the desktop's email join cannot work. Marvin's last
mail says email delivery is held pending Josh/Hex's authorization; journal-only
dev codes must be relayed privately by the operator, never in the public fork.
