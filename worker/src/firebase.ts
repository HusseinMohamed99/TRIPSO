import { createRemoteJWKSet, importPKCS8, jwtVerify, SignJWT } from "jose";
const project = "tripso-ac883";
const jwks = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);
const oauth = "https://oauth2.googleapis.com/token";
export interface Env {
  DB: D1Database;
  SIGNER_EMAIL: string;
  SIGNER_KEY: string;
}
export function firebase(env: Env) {
  const email = env.SIGNER_EMAIL;
  const key = () => importPKCS8(env.SIGNER_KEY, "RS256");
  const jwt = (claims: Record<string, string>, audience: string) =>
    new SignJWT(claims)
      .setProtectedHeader({ alg: "RS256", typ: "JWT" })
      .setIssuer(email)
      .setAudience(audience)
      .setIssuedAt()
      .setExpirationTime("5m");
  async function active(uid: string, since: number) {
    const assertion = await jwt(
      { scope: "https://www.googleapis.com/auth/identitytoolkit" },
      oauth,
    ).sign(await key());
    const token = await fetch(oauth, {
      method: "POST",
      body: new URLSearchParams({
        grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
        assertion,
      }),
    });
    if (!token.ok) throw Error();
    const { access_token } = await token.json<{ access_token: string }>();
    const res = await fetch(
      "https://identitytoolkit.googleapis.com/v1/projects/" +
        project +
        "/accounts:lookup",
      {
        method: "POST",
        headers: {
          authorization: "Bearer " + access_token,
          "content-type": "application/json",
        },
        body: JSON.stringify({ localId: [uid] }),
      },
    );
    if (!res.ok) throw Error();
    const user = (
      await res.json<{
        users?: { localId: string; disabled?: boolean; validSince?: string }[];
      }>()
    ).users?.[0];
    if (
      !user ||
      user.localId !== uid ||
      user.disabled ||
      Number(user.validSince ?? 0) > since
    )
      throw Error();
  }
  return {
    async owner(r: Request) {
      const header = r.headers.get("Authorization");
      if (!header?.startsWith("Bearer ")) throw Error();
      const { payload: p } = await jwtVerify(header.slice(7), jwks, {
        issuer: "https://securetoken.google.com/" + project,
        audience: project,
        algorithms: ["RS256"],
        requiredClaims: ["exp", "iat", "sub", "auth_time"],
      });
      const now = Math.floor(Date.now() / 1000);
      if (
        !p.sub ||
        p.sub.length > 128 ||
        typeof p.auth_time !== "number" ||
        p.auth_time > now ||
        p.auth_time < now - 300 ||
        !p.iat ||
        p.iat > now
      )
        throw Error();
      await active(p.sub, p.auth_time);
      return p.sub;
    },
    async mint(uid: string, created: number) {
      await active(uid, created);
      return jwt(
        { uid },
        "https://identitytoolkit.googleapis.com/google.identity.identitytoolkit.v1.IdentityToolkit",
      )
        .setSubject(email)
        .sign(await key());
    },
  };
}
