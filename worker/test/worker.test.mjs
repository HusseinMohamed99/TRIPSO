import { DatabaseSync } from "node:sqlite";
import { readFileSync } from "node:fs";
import {
  generateKeyPairSync,
  sign,
  randomBytes,
  createHash,
} from "node:crypto";
import test from "node:test";
import assert from "node:assert/strict";
import { handle } from "../src/index.ts";
const rp = "husseinmohamed99.github.io";
const hex = (s) => Buffer.from(s, "hex");
const encode = (b) => b.toString("base64url");
const hash = (b) => createHash("sha256").update(b).digest();
const origin =
  "android:apk-key-hash:" +
  encode(
    hex("4db86d36208e9bb45bdf3db815748be008a5f39ef3dabfa7e41a08ba643951a5"),
  );
function fixture(purpose) {
  const sqlite = new DatabaseSync(":memory:");
  sqlite.exec(readFileSync("migrations/0001.sql", "utf8"));
  const db = {
    prepare(q) {
      return {
        bind(...args) {
          const stmt = sqlite.prepare(q);
          return {
            first: () => stmt.get(...args),
            run: () => ({ meta: stmt.run(...args) }),
          };
        },
      };
    },
    batch: (list) => list.map((x) => x.run()),
  };
  const identity = {
    owner: async (r) => {
      if (!r.headers.has("authorization")) throw Error();
      return r.headers.get("authorization");
    },
    mint: async (uid) => "test:" + uid,
  };
  return async (
    path,
    response,
    status = 200,
    user = "alice",
    kind = purpose,
  ) => {
    const body = JSON.stringify({
      purpose: kind,
      relyingPartyId: rp,
      response,
    });
    const r = new Request("https://example.org/passkeys/" + path, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "content-length": String(Buffer.byteLength(body)),
        ...(user ? { authorization: user } : {}),
      },
      body,
    });
    const res = await handle(r, db, identity);
    assert.equal(res.status, status, path);
    return res.json();
  };
}
for (const purpose of ["passkey", "restore"])
  test(purpose + " signed round trip and negative cases", async () => {
    const post = fixture(purpose);
    const { privateKey, publicKey } = generateKeyPairSync("ec", {
      namedCurve: "prime256v1",
    });
    const id = randomBytes(32);
    const wrap = (response) => ({
      type: "public-key",
      id: encode(id),
      rawId: encode(id),
      clientExtensionResults: {},
      response,
    });
    const jwk = publicKey.export({ format: "jwk" });
    const flags = purpose === "passkey" ? 5 : 1;
    const auth = Buffer.concat([
      hash(rp),
      Buffer.from([flags | 64]),
      Buffer.alloc(20),
      hex("0020"),
      id,
      hex("a5010203262001215820"),
      Buffer.from(jwk.x, "base64url"),
      hex("225820"),
      Buffer.from(jwk.y, "base64url"),
    ]);
    // CBOR {fmt:"none",attStmt:{},authData:...}
    const attestationObject = encode(
      Buffer.concat([
        hex("a363666d74646e6f6e656761747453746d74a068617574684461746158"),
        Buffer.from([auth.length]),
        auth,
      ]),
    );
    await post("register/options", null, 403, null);
    const options = await post("register/options");
    const registration = wrap({
      attestationObject,
      clientDataJSON: encode(
        Buffer.from(
          JSON.stringify({
            type: "webauthn.create",
            origin,
            challenge: options.challenge,
          }),
        ),
      ),
    });
    await post("register/verify", registration, 403, "bob");
    await post("register/verify", registration);
    await post("register/verify", registration, 403);
    async function assertion(
      site = origin,
      flag = flags,
      count = 1,
      kind = purpose,
    ) {
      const { challenge } = await post(
        "authenticate/options",
        null,
        200,
        null,
        kind,
      );
      const data = Buffer.from(
        JSON.stringify({ type: "webauthn.get", origin: site, challenge }),
      );
      const ad = Buffer.concat([hash(rp), Buffer.from([flag, 0, 0, 0, count])]);
      return wrap({
        authenticatorData: encode(ad),
        userHandle: options.user.id,
        clientDataJSON: encode(data),
        signature: encode(
          sign("sha256", Buffer.concat([ad, hash(data)]), privateKey),
        ),
      });
    }
    const verify = "authenticate/verify";
    const other = purpose === "restore" ? "passkey" : "restore";
    await post(
      verify,
      await assertion(origin, flags, 1, other),
      403,
      null,
      other,
    );
    await post(verify, await assertion("https://example.org"), 403);
    await post(verify, await assertion(origin, 0), 403);
    if (flags === 5) await post(verify, await assertion(origin, 1), 403);
    const bad = await assertion();
    bad.response.signature = encode(randomBytes(64));
    await post(verify, bad, 403);
    const valid = await assertion();
    assert.equal((await post(verify, valid)).customToken, "test:alice");
    await post(verify, valid, 403);
    await post(verify, await assertion(), 403);
    await post("revoke", null, 403, null);
    await post("revoke", null, 200, "bob");
    await post(verify, await assertion(origin, flags, 2));
    await post("revoke");
    await post(verify, await assertion(origin, flags, 3), 403);
  });
test("limits requests", async () => {
  const post = fixture("passkey");
  for (let i = 0; i < 40; i++) await post("authenticate/options");
  await post("authenticate/options", null, 429);
});
