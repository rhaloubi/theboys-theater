"use client";

import { useRouter } from "next/navigation";
import { useEffect, useMemo, useState } from "react";
import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { TbtMark } from "@/components/brand/tbt-logo";

type Status = "pending" | "approved" | "rejected" | "suspended";
type Action =
  | "approve"
  | "reject"
  | "suspend"
  | "reactivate"
  | "reset-pin"
  | "sign-out-all"
  | "make-admin"
  | "remove-admin";

interface AdminAccount {
  id: string;
  email: string;
  displayName: string;
  avatarColor: string;
  role: "user" | "admin";
  status: Status;
  hasPin: boolean;
  requestNote: string | null;
  reviewedAt: string | null;
  reviewedBy: string | null;
  reviewReason: string | null;
  lastLoginAt: string | null;
  createdAt: string | null;
}

interface Stats {
  accounts: Record<Status, number>;
  activeSessionsLast7Days: number;
}

class UnauthorizedError extends Error {}

async function api<T>(path: string, init?: RequestInit): Promise<T> {
  const res = await fetch(`/api/v1/admin${path}`, {
    ...init,
    headers: { "content-type": "application/json", ...(init?.headers ?? {}) },
  });
  const body = (await res.json().catch(() => ({}))) as T & { error?: string };
  if (res.status === 401) throw new UnauthorizedError(body.error ?? "Signed out");
  if (!res.ok) throw new Error(body.error ?? `Request failed (${res.status})`);
  return body;
}

const TABS: Array<{ id: Status | "all"; label: string }> = [
  { id: "pending", label: "Requests" },
  { id: "approved", label: "Members" },
  { id: "suspended", label: "Suspended" },
  { id: "rejected", label: "Declined" },
  { id: "all", label: "All" },
];

const STATUS_STYLE: Record<Status, string> = {
  pending: "bg-amber-500/15 text-amber-300 ring-amber-400/30",
  approved: "bg-emerald-500/15 text-emerald-300 ring-emerald-400/30",
  suspended: "bg-rose-500/15 text-rose-300 ring-rose-400/30",
  rejected: "bg-zinc-500/20 text-zinc-300 ring-zinc-400/30",
};

function timeAgo(iso: string | null): string {
  if (!iso) return "never";
  const s = Math.max(1, Math.round((Date.now() - new Date(iso).getTime()) / 1000));
  if (s < 60) return "just now";
  const m = Math.round(s / 60);
  if (m < 60) return `${m} min ago`;
  const h = Math.round(m / 60);
  if (h < 24) return `${h} h ago`;
  const d = Math.round(h / 24);
  if (d < 30) return `${d} d ago`;
  return new Date(iso).toLocaleDateString();
}

interface DialogState {
  account: AdminAccount;
  action: Action | "delete";
  title: string;
  body: string;
  confirm: string;
  danger?: boolean;
  withReason?: boolean;
}

export function AdminDashboard({ username }: { username: string }) {
  const router = useRouter();
  const qc = useQueryClient();
  const [tab, setTab] = useState<Status | "all">("pending");
  const [search, setSearch] = useState("");
  const [query, setQuery] = useState("");
  const [dialog, setDialog] = useState<DialogState | null>(null);
  const [reason, setReason] = useState("");
  const [toast, setToast] = useState<{ text: string; error?: boolean } | null>(null);

  // Debounce the search box.
  useEffect(() => {
    const t = setTimeout(() => setQuery(search.trim()), 300);
    return () => clearTimeout(t);
  }, [search]);

  useEffect(() => {
    if (!toast) return;
    const t = setTimeout(() => setToast(null), 3000);
    return () => clearTimeout(t);
  }, [toast]);

  const onAuthError = (err: unknown) => {
    if (err instanceof UnauthorizedError) {
      router.replace("/admin/login");
      router.refresh();
    }
  };

  const stats = useQuery({
    queryKey: ["admin", "stats"],
    queryFn: () => api<Stats>("/stats"),
    refetchInterval: 30_000,
  });

  const accounts = useQuery({
    queryKey: ["admin", "accounts", tab, query],
    queryFn: () => {
      const p = new URLSearchParams();
      if (tab !== "all") p.set("status", tab);
      if (query) p.set("q", query);
      return api<{ items: AdminAccount[] }>(`/accounts?${p}`);
    },
    refetchInterval: 30_000,
  });

  useEffect(() => {
    onAuthError(stats.error ?? accounts.error);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [stats.error, accounts.error]);

  const pendingCount = stats.data?.accounts.pending ?? 0;
  useEffect(() => {
    document.title = pendingCount ? `(${pendingCount}) Admin · TBT` : "Admin · TBT";
  }, [pendingCount]);

  const mutate = useMutation({
    mutationFn: async (d: { id: string; action: Action | "delete"; reason?: string }) =>
      d.action === "delete"
        ? api(`/accounts/${d.id}`, { method: "DELETE" })
        : api(`/accounts/${d.id}`, {
            method: "PATCH",
            body: JSON.stringify({ action: d.action, reason: d.reason || undefined }),
          }),
    onSuccess: (_, d) => {
      const verbs: Record<string, string> = {
        approve: "approved",
        reject: "declined",
        suspend: "suspended",
        reactivate: "reactivated",
        "reset-pin": "PIN reset",
        "sign-out-all": "signed out everywhere",
        "make-admin": "is now an admin",
        "remove-admin": "is no longer an admin",
        delete: "deleted",
      };
      setToast({ text: `${dialogName(d.id)} ${verbs[d.action]}` });
      qc.invalidateQueries({ queryKey: ["admin"] });
    },
    onError: (err) => {
      onAuthError(err);
      setToast({ text: err instanceof Error ? err.message : "Action failed", error: true });
    },
  });

  const items = useMemo(() => accounts.data?.items ?? [], [accounts.data]);
  const nameById = useMemo(() => new Map(items.map((a) => [a.id, a.displayName])), [items]);
  const dialogName = (id: string) => nameById.get(id) ?? "Account";

  function run(account: AdminAccount, action: Action) {
    const presets: Partial<Record<Action, Omit<DialogState, "account" | "action">>> = {
      reject: {
        title: `Decline ${account.displayName}?`,
        body: "They won't be able to sign in. You can approve them later.",
        confirm: "Decline",
        danger: true,
        withReason: true,
      },
      suspend: {
        title: `Suspend ${account.displayName}?`,
        body: "They are signed out on every device right away.",
        confirm: "Suspend",
        danger: true,
        withReason: true,
      },
      "sign-out-all": {
        title: "Sign out all devices?",
        body: `${account.displayName} will need their password to sign in again.`,
        confirm: "Sign out",
      },
      "reset-pin": {
        title: "Reset PIN?",
        body: `Removes ${account.displayName}'s PIN. Use it when they forgot it.`,
        confirm: "Reset PIN",
      },
      "make-admin": {
        title: `Make ${account.displayName} an admin?`,
        body: "They can manage accounts from the mobile API with their own login.",
        confirm: "Make admin",
      },
    };
    const preset = presets[action];
    if (!preset) {
      mutate.mutate({ id: account.id, action });
      return;
    }
    setReason("");
    setDialog({ account, action, ...preset });
  }

  function askDelete(account: AdminAccount) {
    setDialog({
      account,
      action: "delete",
      title: `Delete ${account.displayName}?`,
      body: "Permanently removes the account with its history, searches and list. This can't be undone.",
      confirm: "Delete forever",
      danger: true,
    });
  }

  async function logout() {
    await fetch("/api/v1/admin/auth/logout", { method: "POST" }).catch(() => {});
    router.replace("/admin/login");
    router.refresh();
  }

  const s = stats.data?.accounts;

  return (
    <div className="relative min-h-screen flex-1 overflow-hidden">
      {/* Ambient glow */}
      <div className="pointer-events-none fixed inset-0 -z-0">
        <div className="absolute -top-48 left-1/4 h-[28rem] w-[28rem] rounded-full bg-primary/15 blur-3xl" />
        <div className="absolute top-1/3 -right-40 h-[26rem] w-[26rem] rounded-full bg-fuchsia-600/10 blur-3xl" />
      </div>

      <header className="sticky top-0 z-30 border-b border-white/10 bg-[#141414]/80 backdrop-blur-xl">
        <div className="mx-auto flex h-16 max-w-6xl items-center gap-3 px-4 sm:px-6">
          <TbtMark />
          <div className="leading-tight">
            <p className="font-semibold">Control Room</p>
            <p className="text-muted text-xs">Signed in as {username}</p>
          </div>
          <div className="flex-1" />
          <button
            onClick={() => qc.invalidateQueries({ queryKey: ["admin"] })}
            className="rounded-lg border border-white/10 px-3 py-2 text-sm text-white/80 transition hover:bg-white/5"
          >
            Refresh
          </button>
          <button
            onClick={logout}
            className="rounded-lg bg-white/10 px-3 py-2 text-sm font-medium transition hover:bg-white/15"
          >
            Sign out
          </button>
        </div>
      </header>

      <main className="relative z-10 mx-auto max-w-6xl space-y-8 px-4 py-8 sm:px-6">
        {/* Stats */}
        <section className="grid grid-cols-2 gap-3 md:grid-cols-5">
          <StatCard label="Waiting for you" value={s?.pending} accent="from-amber-500/30" highlight={!!s?.pending} />
          <StatCard label="Members" value={s?.approved} accent="from-emerald-500/25" />
          <StatCard label="Suspended" value={s?.suspended} accent="from-rose-500/25" />
          <StatCard label="Declined" value={s?.rejected} accent="from-zinc-500/25" />
          <StatCard label="Active devices (7d)" value={stats.data?.activeSessionsLast7Days} accent="from-sky-500/25" />
        </section>

        {/* Toolbar */}
        <section className="flex flex-col gap-3 md:flex-row md:items-center">
          <div className="flex gap-1 overflow-x-auto rounded-xl border border-white/10 bg-white/5 p-1">
            {TABS.map((t) => {
              const count = t.id === "all" ? undefined : s?.[t.id];
              const active = tab === t.id;
              return (
                <button
                  key={t.id}
                  onClick={() => setTab(t.id)}
                  className={`relative flex shrink-0 items-center gap-2 rounded-lg px-3.5 py-2 text-sm font-medium transition ${
                    active
                      ? "bg-gradient-to-r from-primary to-rose-500 text-white shadow-lg shadow-primary/25"
                      : "text-white/70 hover:bg-white/5 hover:text-white"
                  }`}
                >
                  {t.label}
                  {count !== undefined && count > 0 && (
                    <span
                      className={`rounded-full px-1.5 text-xs ${active ? "bg-white/25" : t.id === "pending" ? "bg-amber-400 text-black" : "bg-white/10"}`}
                    >
                      {count}
                    </span>
                  )}
                </button>
              );
            })}
          </div>
          <div className="relative md:ml-auto md:w-72">
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search name or email…"
              className="h-11 w-full rounded-xl border border-white/10 bg-white/5 px-4 text-sm outline-none transition placeholder:text-white/40 focus:border-primary focus:ring-2 focus:ring-primary/25"
            />
          </div>
        </section>

        {/* List */}
        <section>
          {accounts.isLoading ? (
            <div className="grid gap-3 md:grid-cols-2">
              {Array.from({ length: 4 }).map((_, i) => (
                <div key={i} className="h-40 animate-pulse rounded-2xl bg-white/5" />
              ))}
            </div>
          ) : accounts.error && !(accounts.error instanceof UnauthorizedError) ? (
            <EmptyBox title="Couldn't load accounts" text={(accounts.error as Error).message} />
          ) : items.length === 0 ? (
            <EmptyBox
              title={tab === "pending" ? "No one is waiting" : "Nothing here"}
              text={
                tab === "pending"
                  ? "New access requests from the app appear here. This page refreshes every 30 seconds."
                  : query
                    ? `No account matches "${query}".`
                    : "No accounts in this list yet."
              }
            />
          ) : (
            <div className="grid gap-3 md:grid-cols-2">
              {items.map((a, i) => (
                <AccountCard
                  key={a.id}
                  account={a}
                  index={i}
                  busy={mutate.isPending && mutate.variables?.id === a.id}
                  onAction={(action) => run(a, action)}
                  onDelete={() => askDelete(a)}
                />
              ))}
            </div>
          )}
        </section>

        <p className="text-muted pb-6 text-center text-xs">
          Admins manage access only. Members&apos; watch history and searches are private and never shown here.
        </p>
      </main>

      {/* Confirm dialog */}
      {dialog && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4 backdrop-blur-sm"
          onClick={() => setDialog(null)}
        >
          <div
            className="w-full max-w-md rounded-2xl border border-white/10 bg-[#1c1c1c] p-6 shadow-2xl [animation:pop_180ms_ease-out]"
            onClick={(e) => e.stopPropagation()}
          >
            <h2 className="text-lg font-semibold">{dialog.title}</h2>
            <p className="text-muted mt-2 text-sm">{dialog.body}</p>
            {dialog.withReason && (
              <textarea
                value={reason}
                onChange={(e) => setReason(e.target.value)}
                maxLength={280}
                rows={3}
                placeholder="Reason (optional, for your records)"
                className="mt-4 w-full resize-none rounded-lg border border-white/10 bg-white/5 p-3 text-sm outline-none focus:border-primary"
              />
            )}
            <div className="mt-6 flex justify-end gap-2">
              <button
                onClick={() => setDialog(null)}
                className="rounded-lg px-4 py-2 text-sm text-white/80 hover:bg-white/5"
              >
                Cancel
              </button>
              <button
                onClick={() => {
                  mutate.mutate({ id: dialog.account.id, action: dialog.action, reason });
                  setDialog(null);
                }}
                className={`rounded-lg px-4 py-2 text-sm font-semibold text-white ${
                  dialog.danger ? "bg-primary hover:brightness-110" : "bg-white/15 hover:bg-white/20"
                }`}
              >
                {dialog.confirm}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Toast */}
      {toast && (
        <div className="fixed bottom-6 left-1/2 z-50 -translate-x-1/2 [animation:rise_220ms_ease-out]">
          <div
            className={`rounded-xl border px-4 py-3 text-sm shadow-2xl backdrop-blur-xl ${
              toast.error ? "border-primary/40 bg-primary/20 text-red-100" : "border-white/10 bg-black/80"
            }`}
          >
            {toast.text}
          </div>
        </div>
      )}

      <style>{`
        @keyframes pop { from { opacity: 0; transform: scale(.95) } to { opacity: 1; transform: scale(1) } }
        @keyframes rise { from { opacity: 0; transform: translate(-50%, 12px) } to { opacity: 1; transform: translate(-50%, 0) } }
        @keyframes cardIn { from { opacity: 0; transform: translateY(10px) } to { opacity: 1; transform: translateY(0) } }
      `}</style>
    </div>
  );
}

function StatCard({
  label,
  value,
  accent,
  highlight = false,
}: {
  label: string;
  value: number | undefined;
  accent: string;
  highlight?: boolean;
}) {
  return (
    <div
      className={`relative overflow-hidden rounded-2xl border bg-gradient-to-br ${accent} to-transparent p-4 ${
        highlight ? "border-amber-400/40 shadow-lg shadow-amber-500/10" : "border-white/10"
      }`}
    >
      <p className="text-muted text-xs font-medium tracking-wide uppercase">{label}</p>
      <p className="mt-2 text-3xl font-bold tabular-nums">
        {value ?? <span className="inline-block h-8 w-10 animate-pulse rounded bg-white/10" />}
      </p>
      {highlight && <span className="absolute top-3 right-3 h-2.5 w-2.5 animate-ping rounded-full bg-amber-400" />}
    </div>
  );
}

function EmptyBox({ title, text }: { title: string; text: string }) {
  return (
    <div className="rounded-2xl border border-dashed border-white/15 bg-white/[0.02] px-6 py-16 text-center">
      <p className="text-lg font-semibold">{title}</p>
      <p className="text-muted mx-auto mt-2 max-w-md text-sm">{text}</p>
    </div>
  );
}

function AccountCard({
  account: a,
  index,
  busy,
  onAction,
  onDelete,
}: {
  account: AdminAccount;
  index: number;
  busy: boolean;
  onAction: (action: Action) => void;
  onDelete: () => void;
}) {
  const btn = "rounded-lg px-3 py-1.5 text-xs font-semibold transition disabled:opacity-40";
  return (
    <article
      className={`group relative rounded-2xl border border-white/10 bg-white/[0.03] p-5 transition hover:border-white/20 hover:bg-white/[0.05] ${
        busy ? "opacity-60" : ""
      }`}
      style={{ animation: `cardIn 300ms ease-out ${Math.min(index, 10) * 40}ms both` }}
    >
      <div className="flex items-start gap-3">
        <div
          className="flex h-11 w-11 shrink-0 items-center justify-center rounded-full text-lg font-bold shadow-lg"
          style={{ background: `linear-gradient(135deg, ${a.avatarColor}, #000a)` }}
        >
          {a.displayName.slice(0, 1).toUpperCase()}
        </div>
        <div className="min-w-0 flex-1">
          <div className="flex flex-wrap items-center gap-2">
            <p className="truncate font-semibold">{a.displayName}</p>
            <span className={`rounded-full px-2 py-0.5 text-[11px] font-semibold capitalize ring-1 ${STATUS_STYLE[a.status]}`}>
              {a.status}
            </span>
            {a.role === "admin" && (
              <span className="rounded-full bg-primary/20 px-2 py-0.5 text-[11px] font-semibold text-red-200 ring-1 ring-primary/40">
                admin
              </span>
            )}
            {a.hasPin && (
              <span className="rounded-full bg-white/10 px-2 py-0.5 text-[11px] text-white/70" title="PIN lock on">
                PIN
              </span>
            )}
          </div>
          <p className="text-muted truncate text-sm">{a.email}</p>
        </div>
      </div>

      {a.requestNote && (
        <blockquote className="mt-4 rounded-lg border-l-2 border-primary/60 bg-black/30 px-3 py-2 text-sm text-white/85 italic">
          “{a.requestNote}”
        </blockquote>
      )}

      <dl className="text-muted mt-4 grid grid-cols-2 gap-x-4 gap-y-1 text-xs">
        <div>
          <dt className="inline text-white/40">Requested </dt>
          <dd className="inline">{timeAgo(a.createdAt)}</dd>
        </div>
        <div>
          <dt className="inline text-white/40">Last sign-in </dt>
          <dd className="inline">{timeAgo(a.lastLoginAt)}</dd>
        </div>
        {a.reviewedAt && (
          <div className="col-span-2">
            <dt className="inline text-white/40">Reviewed </dt>
            <dd className="inline">
              {timeAgo(a.reviewedAt)}
              {a.reviewedBy ? ` by ${a.reviewedBy.replace("dashboard:", "")}` : ""}
              {a.reviewReason ? ` · “${a.reviewReason}”` : ""}
            </dd>
          </div>
        )}
      </dl>

      <div className="mt-4 flex flex-wrap gap-2 border-t border-white/5 pt-4">
        {a.status === "pending" && (
          <>
            <button disabled={busy} onClick={() => onAction("approve")} className={`${btn} bg-emerald-500 text-black hover:bg-emerald-400`}>
              ✓ Approve
            </button>
            <button disabled={busy} onClick={() => onAction("reject")} className={`${btn} bg-white/10 hover:bg-white/15`}>
              Decline
            </button>
          </>
        )}
        {a.status === "approved" && (
          <>
            {a.hasPin && (
              <button disabled={busy} onClick={() => onAction("reset-pin")} className={`${btn} bg-white/10 hover:bg-white/15`}>
                Reset PIN
              </button>
            )}
            <button disabled={busy} onClick={() => onAction("sign-out-all")} className={`${btn} bg-white/10 hover:bg-white/15`}>
              Sign out devices
            </button>
            <button
              disabled={busy}
              onClick={() => onAction(a.role === "admin" ? "remove-admin" : "make-admin")}
              className={`${btn} bg-white/10 hover:bg-white/15`}
            >
              {a.role === "admin" ? "Remove admin" : "Make admin"}
            </button>
            <button disabled={busy} onClick={() => onAction("suspend")} className={`${btn} bg-rose-500/20 text-rose-200 hover:bg-rose-500/30`}>
              Suspend
            </button>
          </>
        )}
        {a.status === "suspended" && (
          <button disabled={busy} onClick={() => onAction("reactivate")} className={`${btn} bg-emerald-500 text-black hover:bg-emerald-400`}>
            Reactivate
          </button>
        )}
        {a.status === "rejected" && (
          <button disabled={busy} onClick={() => onAction("approve")} className={`${btn} bg-emerald-500 text-black hover:bg-emerald-400`}>
            Approve anyway
          </button>
        )}
        {a.status !== "pending" && (
          <button
            disabled={busy}
            onClick={onDelete}
            className={`${btn} ml-auto text-white/40 hover:bg-primary/15 hover:text-red-200`}
          >
            Delete
          </button>
        )}
      </div>
    </article>
  );
}
