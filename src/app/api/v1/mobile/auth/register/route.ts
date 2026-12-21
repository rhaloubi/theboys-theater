import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { connectDB } from "@/lib/db/mongodb";
import { PROFILE_AVATAR_COLORS } from "@/lib/constants/profiles";
import { hashSecret } from "@/lib/accounts/crypto";
import { Account } from "@/lib/accounts/models";

const schema = z.object({
  email: z.email().max(160),
  password: z
    .string()
    .min(8, "Password must be at least 8 characters")
    .max(128),
  displayName: z.string().trim().min(2).max(32),
  note: z.string().trim().max(280).nullish(),
});

/** Creates an account in `pending` status. An admin must approve it before login works. */
export async function POST(request: Request) {
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const parsed = schema.safeParse(body);
    if (!parsed.success) {
      return jsonError(
        parsed.error.issues[0]?.message ?? "Invalid details",
        400,
        "VALIDATION_ERROR",
      );
    }

    await connectDB();
    const email = parsed.data.email.toLowerCase();
    if (await Account.exists({ email })) {
      return jsonError(
        "An account with this email already exists.",
        409,
        "EMAIL_TAKEN",
      );
    }

    const color =
      PROFILE_AVATAR_COLORS[
        Math.floor(Math.random() * PROFILE_AVATAR_COLORS.length)
      ];

    await Account.create({
      email,
      displayName: parsed.data.displayName,
      passwordHash: await hashSecret(parsed.data.password),
      requestNote: parsed.data.note || null,
      avatarColor: color,
      status: "pending",
      role: "user",
    });

    return jsonData(
      {
        status: "pending",
        message: "Request sent. You can sign in once an admin approves it.",
      },
      { status: 201 },
    );
  });
}
