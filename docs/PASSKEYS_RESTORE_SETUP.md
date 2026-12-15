# Tripso passkeys and Restore Credentials readiness

Status in 2.6.0: the Flutter client is implemented and fails closed, but
passkey/restore sign-in is **not live** until a WebAuthn relying-party backend
and domain association are deployed. Firebase Auth alone cannot verify
WebAuthn attestation/assertions or store credential public keys.

## Client contract implemented

Build-time configuration (no secrets in the app):

```text
--dart-define=PASSKEY_API_BASE_URL=https://<backend-host>
--dart-define=PASSKEY_RP_ID=<relying-party-domain>
```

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

Firebase Cloud Functions requires the Blaze plan. Because Tripso's standing
rule is nothing paid, choosing Blaze or another hosted backend is an owner
decision; this repository does not silently enable billing.

## Domain association requirements

The RP ID is permanent for issued credentials. Prefer an owner-controlled
custom domain over a GitHub Pages subdomain. If
`husseinmohamed99.github.io` is chosen, association files must be at the
domain root, not under `/TRIPSO/`:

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
