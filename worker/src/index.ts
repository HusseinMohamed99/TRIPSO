import {
  generateRegistrationOptions,
  generateAuthenticationOptions,
  verifyRegistrationResponse,
  verifyAuthenticationResponse,
  type RegistrationResponseJSON,
  type AuthenticationResponseJSON,
} from "@simplewebauthn/server";
import { base64url } from "jose";
import { firebase, type Env } from "./firebase.ts";

const rpID = "husseinmohamed99.github.io";
const origin =
  "android:apk-key-hash:" +
  base64url.encode(
    Uint8Array.from(
      "4db86d36208e9bb45bdf3db815748be008a5f39ef3dabfa7e41a08ba643951a5".match(
        /../g,
      )!,
      (x) => parseInt(x, 16),
    ),
  );
const hash = async (s: string) =>
  new Uint8Array(
    await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s)),
  );
const reply = (body: unknown, status = 200) =>
  Response.json(body, { status, headers: { "Cache-Control": "no-store" } });
type Credential = {
  uid: string;
  public_key: string;
  counter: number;
  created: number;
};

export async function handle(
  r: Request,
  db: D1Database,
  identity: ReturnType<typeof firebase>,
) {
  try {
    const path = new URL(r.url).pathname;
    if (
      r.method !== "POST" ||
      !/^\/passkeys\/(?:(register|authenticate)\/(options|verify)|revoke)$/.test(
        path,
      )
    )
      return reply({}, 404);
    if (
      !r.headers.get("content-type")?.startsWith("application/json") ||
      Number(r.headers.get("content-length") ?? Infinity) > 65536
    )
      return reply({}, 413);
    const now = Math.floor(Date.now() / 1000);
    const sql = (query: string, ...args: (string | number)[]) =>
      db.prepare(query).bind(...args);
    const bucket = base64url.encode(
      await hash(
        Math.floor(now / 60) + ":" + r.headers.get("CF-Connecting-IP"),
      ),
    );
    const allowed = await sql(
      "INSERT INTO limits VALUES (?,?,1) ON CONFLICT(bucket) DO UPDATE SET hits=hits+1 WHERE hits<40 RETURNING hits",
      bucket,
      now + 60,
    ).first();
    if (!allowed) return reply({}, 429);
    if (Math.random() < 0.1)
      await db.batch(
        ["limits", "challenges"].map((table) =>
          sql(
            "DELETE FROM " +
              table +
              " WHERE rowid IN (SELECT rowid FROM " +
              table +
              " WHERE expires<=? LIMIT 100)",
            now,
          ),
        ),
      );
    if (path === "/passkeys/revoke") {
      const uid = await identity.owner(r);
      await db.batch([
        sql("DELETE FROM challenges WHERE uid=?", uid),
        sql("DELETE FROM credentials WHERE uid=?", uid),
      ]);
      return reply({ revoked: true });
    }
    const { purpose, relyingPartyId, response } = await r.json<{
      purpose: string;
      relyingPartyId?: string;
      response: RegistrationResponseJSON | AuthenticationResponseJSON;
    }>();
    if (purpose !== "passkey" && purpose !== "restore") throw Error();
    const [, , op, step] = path.split("/");
    const register = op === "register";
    const uid = register ? await identity.owner(r) : "";
    const uv = purpose === "passkey";
    const userVerification = uv ? "required" : "discouraged";
    const userID = await hash(purpose + ":" + uid);
    if (step === "options") {
      if (relyingPartyId !== rpID) throw Error();
      const options = register
        ? await generateRegistrationOptions({
            rpID,
            rpName: "Tripso",
            userID,
            userName: "Tripso " + base64url.encode(userID).slice(0, 10),
            userDisplayName: "Tripso",
            supportedAlgorithmIDs: [-7],
            authenticatorSelection: {
              residentKey: "required",
              userVerification,
            },
          })
        : await generateAuthenticationOptions({
            rpID,
            userVerification,
            allowCredentials: [],
          });
      await sql(
        "INSERT INTO challenges VALUES(?,?,?,?,?)",
        options.challenge,
        op,
        purpose,
        uid,
        now + 120,
      ).run();
      return reply(options);
    }
    const client = JSON.parse(
      new TextDecoder().decode(
        base64url.decode(response.response.clientDataJSON),
      ),
    );
    if (
      client.crossOrigin ||
      client.topOrigin ||
      typeof client.challenge !== "string" ||
      response.id !== response.rawId
    )
      throw Error();
    const args = [client.challenge, op, purpose, uid, now];
    const match =
      "challenge=? AND operation=? AND purpose=? AND uid=? AND expires>?";
    const consume = sql(
      "DELETE FROM challenges WHERE " + match + " RETURNING challenge",
      ...args,
    );
    const common = {
      expectedChallenge: client.challenge,
      expectedRPID: rpID,
      expectedOrigin: origin,
      requireUserVerification: uv,
    };
    if (register) {
      if (
        !(await sql("SELECT 1 FROM challenges WHERE " + match, ...args).first())
      )
        throw Error();
      const result = await verifyRegistrationResponse({
        ...common,
        response: response as RegistrationResponseJSON,
        supportedAlgorithmIDs: [-7],
      });
      if (!result.verified) throw Error();
      const c = result.registrationInfo.credential;
      if (c.id !== response.id) throw Error();
      // A concurrent revocation removes the pending challenge before this transaction.
      const [insert] = await db.batch([
        sql(
          "INSERT OR IGNORE INTO credentials SELECT ?,uid,purpose,?,?,? FROM challenges WHERE " +
            match,
          c.id,
          base64url.encode(c.publicKey),
          c.counter,
          now,
          ...args,
        ),
        consume,
      ]);
      if (insert.meta.changes !== 1) throw Error();
      return reply({ verified: true });
    }
    if (!(await consume.first())) throw Error();
    const record = await sql(
      "SELECT * FROM credentials WHERE id=? AND purpose=?",
      response.id,
      purpose,
    ).first<Credential>();
    if (!record) throw Error();
    const assertion = response as AuthenticationResponseJSON;
    if (
      assertion.response.userHandle !==
      base64url.encode(await hash(purpose + ":" + record.uid))
    )
      throw Error();
    const result = await verifyAuthenticationResponse({
      ...common,
      response: assertion,
      credential: {
        id: response.id,
        publicKey: new Uint8Array(base64url.decode(record.public_key)),
        counter: record.counter,
      },
    });
    if (!result.verified) throw Error();
    const customToken = await identity.mint(record.uid, record.created);
    if (
      !(await sql(
        "UPDATE credentials SET counter=? WHERE id=? AND uid=? AND public_key=? AND counter=? AND purpose=? RETURNING id",
        result.authenticationInfo.newCounter,
        response.id,
        record.uid,
        record.public_key,
        record.counter,
        purpose,
      ).first())
    )
      throw Error();
    return reply({ customToken });
  } catch {
    return reply({ error: "Request rejected" }, 403);
  }
}
export default {
  fetch(r: Request, env: Env) {
    return handle(r, env.DB, firebase(env));
  },
};
