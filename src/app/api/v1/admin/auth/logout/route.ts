import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData } from "@/lib/api/response";
import { clearAdminCookieOptions, destroyAdminSession } from "@/lib/accounts/admin-dashboard";

export async function POST() {
  return withErrorHandling(async () => {
    await destroyAdminSession();
    const res = jsonData({ success: true });
    res.cookies.set(clearAdminCookieOptions());
    return res;
  });
}
