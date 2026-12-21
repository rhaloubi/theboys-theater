import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { adminCookieOptions, adminLogin, clientIp, isSameOrigin } from "@/lib/accounts/admin-dashboard";

const schema = z.object({
  username: z.string().trim().min(1).max(64),
  password: z.string().min(1).max(200),
});

/** Web dashboard sign-in. Sets an httpOnly, SameSite=Strict cookie for 12 hours. */
export async function POST(request: Request) {
  if (!isSameOrigin(request)) {
    return jsonError("Cross-site request blocked", 403, "BAD_ORIGIN");
  }
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const parsed = schema.safeParse(body);
    if (!parsed.success) return jsonError("Wrong username or password.", 401, "INVALID_CREDENTIALS");

    const result = await adminLogin(parsed.data.username, parsed.data.password, clientIp(request));
    if (!result.ok) {
      if (result.reason === "unconfigured") {
        return jsonError("Admin login is not configured on the server (ADMIN_PASSWORD_HASH).", 503, "ADMIN_NOT_CONFIGURED");
      }
      if (result.reason === "locked") {
        return jsonError(`Too many attempts. Try again in ${result.retryMinutes} min.`, 429, "LOGIN_LOCKED");
      }
      return jsonError("Wrong username or password.", 401, "INVALID_CREDENTIALS");
    }

    const res = jsonData({ success: true });
    res.cookies.set(adminCookieOptions(result.token, result.expiresAt));
    return res;
  });
}
