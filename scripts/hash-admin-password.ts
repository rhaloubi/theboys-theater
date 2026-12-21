/**
 * Prints the ADMIN_PASSWORD_HASH env value for the web admin dashboard.
 *
 *   npm run hash-admin-password -- 'your-password'
 */
import { hashSecret } from "../src/lib/accounts/crypto";

const password = process.argv[2];
if (!password || password.length < 8) {
  console.error("Usage: npm run hash-admin-password -- '<password (8+ chars)>'");
  process.exit(1);
}

hashSecret(password).then((hash) => {
  // `.` instead of `$` so dotenv / Vercel don't try to expand it.
  console.log(`ADMIN_PASSWORD_HASH=${hash.replaceAll("$", ".")}`);
});
