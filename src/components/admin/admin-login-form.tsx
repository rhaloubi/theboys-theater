"use client";

import Image from "next/image";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { TbtMark } from "@/components/brand/tbt-logo";

export function AdminLoginForm() {
  const router = useRouter();
  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [show, setShow] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [shake, setShake] = useState(false);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setError(null);
    setLoading(true);
    try {
      const res = await fetch("/api/v1/admin/auth/login", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ username, password }),
      });
      if (!res.ok) {
        const body = (await res.json().catch(() => ({}))) as { error?: string };
        throw new Error(body.error ?? "Sign in failed");
      }
      router.replace("/admin");
      router.refresh();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Sign in failed");
      setPassword("");
      setShake(true);
      setTimeout(() => setShake(false), 250);
      setLoading(false);
    }
  }

  return (
    <div className="relative flex min-h-screen flex-1 items-center justify-center overflow-hidden px-4 py-12">
      <div className="pointer-events-none absolute inset-0">
        <Image src="/movies.jpg" alt="" fill priority sizes="100vw" className="scale-110 object-cover blur-md" />
        <div className="absolute inset-0 bg-gradient-to-b from-black/80 via-black/70 to-[#141414]" />
        <div className="absolute -top-40 -left-40 h-96 w-96 animate-pulse rounded-full bg-primary/30 blur-3xl" />
        <div className="absolute -right-32 -bottom-40 h-96 w-96 animate-pulse rounded-full bg-fuchsia-600/20 blur-3xl [animation-delay:1.5s]" />
      </div>

      <div
        className={`relative z-10 w-full max-w-sm rounded-2xl border border-white/10 bg-black/50 p-8 shadow-2xl backdrop-blur-xl ${shake ? "animate-shake" : ""}`}
      >
        <div className="mb-8 flex flex-col items-center gap-3 text-center">
          <TbtMark size="lg" className="shadow-lg shadow-primary/30 ring-white/20" />
          <div>
            <h1 className="text-2xl font-bold tracking-tight">Control Room</h1>
            <p className="text-muted mt-1 text-sm">Admins only. Every attempt is rate-limited.</p>
          </div>
        </div>

        <form onSubmit={submit} className="space-y-4">
          <label className="block">
            <span className="text-muted mb-1.5 block text-xs font-medium tracking-wider uppercase">Username</span>
            <input
              value={username}
              onChange={(e) => setUsername(e.target.value)}
              autoComplete="username"
              autoCapitalize="none"
              spellCheck={false}
              autoFocus
              className="h-12 w-full rounded-lg border border-white/15 bg-white/5 px-4 outline-none transition focus:border-primary focus:ring-2 focus:ring-primary/30"
            />
          </label>
          <label className="block">
            <span className="text-muted mb-1.5 block text-xs font-medium tracking-wider uppercase">Password</span>
            <div className="relative">
              <input
                type={show ? "text" : "password"}
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                autoComplete="current-password"
                className="h-12 w-full rounded-lg border border-white/15 bg-white/5 px-4 pr-16 outline-none transition focus:border-primary focus:ring-2 focus:ring-primary/30"
              />
              <button
                type="button"
                onClick={() => setShow((v) => !v)}
                className="text-muted absolute top-1/2 right-3 -translate-y-1/2 rounded px-2 py-1 text-xs font-semibold hover:text-white"
              >
                {show ? "HIDE" : "SHOW"}
              </button>
            </div>
          </label>

          {error && (
            <p role="alert" className="rounded-lg border border-primary/40 bg-primary/10 px-3 py-2 text-sm text-red-200">
              {error}
            </p>
          )}

          <button
            type="submit"
            disabled={loading || !username.trim() || !password}
            className="h-12 w-full rounded-lg bg-gradient-to-r from-primary via-rose-500 to-orange-500 font-semibold text-white shadow-lg shadow-primary/30 transition hover:brightness-110 active:scale-[0.98] disabled:opacity-50"
          >
            {loading ? "Checking…" : "Sign in"}
          </button>
        </form>
      </div>
    </div>
  );
}
