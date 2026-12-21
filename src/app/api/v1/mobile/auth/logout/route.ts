import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData } from "@/lib/api/response";
import { connectDB } from "@/lib/db/mongodb";
import { sha256 } from "@/lib/accounts/crypto";
import { AccountSession } from "@/lib/accounts/models";
import { readBearer } from "@/lib/accounts/auth";

export async function POST(request: Request) {
  return withErrorHandling(async () => {
    const token = readBearer(request);
    if (token) {
      await connectDB();
      await AccountSession.deleteOne({ tokenHash: sha256(token) });
    }
    return jsonData({ success: true });
  });
}
