import { createPrivateKey, sign } from "node:crypto";
import { homedir } from "node:os";

const [method, path, body] = process.argv.slice(2);
const { ASC_KEY_ID: kid, ASC_ISSUER_ID: iss } = process.env;
if (!method || !path?.startsWith("/v1/") || !kid || !iss) {
  console.error("ASC_KEY_ID=… ASC_ISSUER_ID=… bun asc.ts GET|POST|PATCH /v1/… ['<json>']");
  process.exit(2);
}

const encode = (part: object) => Buffer.from(JSON.stringify(part)).toString("base64url");
const now = Math.floor(Date.now() / 1000);
const unsigned = [
  encode({ alg: "ES256", kid, typ: "JWT" }),
  encode({ iss, iat: now, exp: now + 600, aud: "appstoreconnect-v1" }),
].join(".");
const key = createPrivateKey(await Bun.file(`${homedir()}/.appstoreconnect/private_keys/AuthKey_${kid}.p8`).text());
const signature = sign("sha256", Buffer.from(unsigned), { key, dsaEncoding: "ieee-p1363" }).toString("base64url");

const response = await fetch(`https://api.appstoreconnect.apple.com${path}`, {
  method,
  body,
  headers: { Authorization: `Bearer ${unsigned}.${signature}`, "Content-Type": "application/json" },
});
console.error(response.status);
console.log(await response.text());
process.exit(response.ok ? 0 : 1);
