CREATE TABLE challenges (
 challenge TEXT PRIMARY KEY, operation TEXT NOT NULL, purpose TEXT NOT NULL,
 uid TEXT NOT NULL, expires INTEGER NOT NULL
);
CREATE INDEX challenge_expiry ON challenges(expires);
CREATE INDEX pending_user ON challenges(uid);
CREATE TABLE credentials (
 id TEXT PRIMARY KEY, uid TEXT NOT NULL, purpose TEXT NOT NULL,
 public_key TEXT NOT NULL, counter INTEGER NOT NULL, created INTEGER NOT NULL
);
CREATE INDEX credentials_user ON credentials(uid);
CREATE TABLE limits (bucket TEXT PRIMARY KEY, expires INTEGER NOT NULL, hits INTEGER NOT NULL);
CREATE INDEX limits_expiry ON limits(expires);
