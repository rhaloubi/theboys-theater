import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError } from "@/lib/api/response";
import { getAdminSession } from "@/lib/accounts/admin-dashboard";

export async function GET() {
  return withErrorHandling(async () => {
    const session = await getAdminSession();
    if (!session) return jsonError("Admin sign-in required", 401, "UNAUTHORIZED");
    return jsonData({ username: session.username });
  });
}
