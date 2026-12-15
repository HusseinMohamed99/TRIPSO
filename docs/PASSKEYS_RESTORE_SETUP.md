# Tripso passkeys and Restore Credentials readiness

Tripso 2.6.0 uses Cloudflare Workers Free and D1 Free. The signed Android
client defaults to `https://tripso-passkeys.hussein-mohamed-software.workers.dev` with the
permanent RP ID `husseinmohamed99.github.io`. Other platforms are disabled.
Override `PASSKEY_API_BASE_URL` with an empty value to disable the client.

The Worker validates the Android signing origin. Registration and revocation
require Firebase authentication within the last five minutes. Sign in again
if the session is older. A successful options request alone does not verify
Firebase sign-in or device transfer.

## Client contract

Endpoints:

- `POST /passkeys/register/options` with the current Firebase ID token and
  `{purpose: "passkey"|"restore", relyingPartyId}`; returns standard
  `PublicKeyCredentialCreationOptions` JSON.
- `POST /passkeys/register/verify` with the Firebase ID token and
  `{purpose, response}`.
- `POST /passkeys/authenticate/options` with `{purpose, relyingPartyId}`;
  returns standard `PublicKeyCredentialRequestOptions` JSON.
- `POST /passkeys/authenticate/verify` with `{purpose, response}`; returns
  `{customToken}` only after full server verification.

- `POST /passkeys/revoke` with a recent Firebase ID token removes all credentials and pending registrations for that user.

The client rejects a response whose RP ID differs from the configured RP ID.
Restore credentials are created separately from user-facing passkeys and are
cleared on sign-out when configured.

## Backend requirements

The backend must:

1. Verify Firebase ID tokens for registration and bind credentials to that UID.
2. Issue cryptographically random, single-use, short-lived challenges.
3. Verify origin, RP ID hash, attestation/assertion signature, user-presence
   and user-verification flags, credential ID, and signature counter.
4. Store only credential public keys/metadata, separately for passkeys and
   restore keys; never store private keys or passwords.
5. Rate-limit options/verify endpoints and make challenge consumption atomic.
6. Mint Firebase custom tokens with a least-privilege service account.
7. Support credential revocation and account-deletion cleanup.

## Operation

In `worker/`, run `npm ci`, `npm run check`, `npm test` and `npm run dry-run`.
Apply migrations with `npx wrangler d1 migrations apply DB --remote` before
deploying with `npx wrangler deploy`. Keep SIGNER_EMAIL and SIGNER_KEY in
Worker secrets. The dedicated signer only needs firebaseauth.users.get.
Never put its private key in a Flutter build, repository, or CI output.

For HTTP probes use a descriptive User-Agent and JSON content type.
[Cloudflare error 1010](https://developers.cloudflare.com/support/troubleshooting/http-status-codes/cloudflare-1xxx-errors/error-1010/)
can occur before the Worker runs with Python urllib's default header.
The workers.dev integrity check is managed by Cloudflare.

## Domain association requirements

Association files belong at the domain root.

- `https://husseinmohamed99.github.io/.well-known/assetlinks.json`
  with `delegate_permission/common.get_login_creds`, package
  `com.hsmsoftware.tripso`, and SHA-256 fingerprints for every signing
  certificate (including store re-signing).
- `https://husseinmohamed99.github.io/.well-known/apple-app-site-association`
  with the Apple Team ID + `com.hsmsoftware.tripso`; iOS also needs the
  Associated Domains entitlement and an Apple Developer account.

## April 2027 acceptance test

Before claiming readiness, test on two physical Android devices (or a real
device-transfer flow): create account, register restore credential, install/
restore Tripso on the second device, retrieve the restore credential without
typing a password, verify the same Firebase UID and data, sign out, and prove
the restore credential no longer signs in automatically. Repeat passkey
registration/sign-in and revoked-credential cases.
