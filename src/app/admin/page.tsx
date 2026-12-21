import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { getAdminSession } from "@/lib/accounts/admin-dashboard";
import { AdminDashboard } from "@/components/admin/admin-dashboard";

export const metadata: Metadata = { title: "Admin" };

export default async function AdminPage() {
  const session = await getAdminSession().catch(() => null);
  if (!session) redirect("/admin/login");
  return <AdminDashboard username={session.username} />;
}
