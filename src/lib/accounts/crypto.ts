import {
  createHash,
  randomBytes,
  scrypt,
  timingSafeEqual,
  type ScryptOptions,
} from "crypto";

const KEY_LEN = 64;
const PARAMS: ScryptOptions = { N: 16384, r: 8, p: 1 };

function scryptAsync(secret: string, salt: Buffer): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    scrypt(secret, salt, KEY_LEN, PARAMS, (err, key) =>
      err ? reject(err) : resolve(key),
    );
  });
}

/** Format: scrypt$<saltB64>$<hashB64> */
export async function hashSecret(secret: string): Promise<string> {
  const salt = randomBytes(16);
  const key = await scryptAsync(secret, salt);
  return `scrypt$${salt.toString("base64")}$${key.toString("base64")}`;
}

export async function verifySecret(
  secret: string,
  stored: string | null | undefined,
): Promise<boolean> {
  if (!stored) return false;
  const [scheme, saltB64, hashB64] = stored.split("$");
  if (scheme !== "scrypt" || !saltB64 || !hashB64) return false;
  const expected = Buffer.from(hashB64, "base64");
  const actual = await scryptAsync(secret, Buffer.from(saltB64, "base64"));
  return (
    expected.length === actual.length && timingSafeEqual(expected, actual)
  );
}

/** PINs are short, so they are peppered with a server secret before hashing. */
function pepperPin(pin: string): string {
  const pepper = process.env.SESSION_SECRET ?? "dev-secret";
  return `pin:${pin}:${pepper}`;
}

export const hashPin = (pin: string) => hashSecret(pepperPin(pin));
export const verifyPin = (pin: string, stored: string | null | undefined) =>
  verifySecret(pepperPin(pin), stored);

export function generateToken(): string {
  return randomBytes(32).toString("base64url");
}

export function sha256(value: string): string {
  return createHash("sha256").update(value).digest("hex");
}

/** Burns comparable time when the account does not exist (no user enumeration by timing). */
const DUMMY_HASH =
  "scrypt$AAAAAAAAAAAAAAAAAAAAAA==$" + Buffer.alloc(KEY_LEN).toString("base64");
export async function burnPasswordCheck(password: string): Promise<void> {
  await verifySecret(password, DUMMY_HASH);
}
