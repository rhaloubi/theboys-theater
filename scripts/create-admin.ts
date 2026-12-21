/**
 * Creates (or promotes) an admin account for the mobile app / admin dashboard.
 *
 *   ADMIN_EMAIL=you@example.com ADMIN_PASSWORD='a-long-password' ADMIN_NAME=You npm run create-admin
 */
import { connectDB } from "../src/lib/db/mongodb";
import { hashSecret } from "../src/lib/accounts/crypto";
import { Account } from "../src/lib/accounts/models";

async function main() {
  const email = process.env.ADMIN_EMAIL?.trim().toLowerCase();
  const password = process.env.ADMIN_PASSWORD;
  const displayName = process.env.ADMIN_NAME?.trim() || "Admin";

  if (!email || !password || password.length < 8) {
    console.error("Set ADMIN_EMAIL and ADMIN_PASSWORD (min 8 chars). ADMIN_NAME is optional.");
    process.exit(1);
  }

  await connectDB();
  const passwordHash = await hashSecret(password);
  const account = await Account.findOneAndUpdate(
    { email },
    {
      $set: { role: "admin", status: "approved", passwordHash, reviewedAt: new Date(), reviewedBy: "create-admin script" },
      $setOnInsert: { email, displayName },
    },
    { upsert: true, returnDocument: "after" },
  );
  console.log(`✓ Admin ready: ${account.displayName} <${account.email}>`);
  process.exit(0);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
