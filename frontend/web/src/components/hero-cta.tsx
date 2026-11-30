"use client";

import { HeartHandshake, LayoutDashboard, Plus, ShieldCheck } from "lucide-react";
import Link from "next/link";
import { useAuth } from "@/lib/auth";

export function HeroCta() {
  const { ready, user, weddings } = useAuth();

  if (ready && user) {
    if (user.isPlatformAdmin) {
      const isHost = weddings.some((w) => w.role !== "GUEST");
      return (
        <div className="mt-8 flex flex-wrap gap-3">
          <Link href="/admin/platform" className="btn-gold flex items-center gap-2">
            <ShieldCheck size={16} /> Go to Platform Desk
          </Link>
          {isHost && (
            <Link href="/admin" className="btn border border-white/40 text-white hover:bg-white/10 flex items-center gap-2">
              <LayoutDashboard size={16} /> Host Console
            </Link>
          )}
          <Link href="/admin/new" className="btn border border-white/40 text-white hover:bg-white/10 flex items-center gap-2">
            <Plus size={16} /> Create a Wedding
          </Link>
        </div>
      );
    }

    const isHost = weddings.some((w) => w.role !== "GUEST");
    if (isHost) {
      return (
        <div className="mt-8 flex flex-wrap gap-3">
          <Link href="/admin" className="btn-gold flex items-center gap-2">
            <LayoutDashboard size={16} /> Go to My Console
          </Link>
          <Link href="/admin/new" className="btn border border-white/40 text-white hover:bg-white/10 flex items-center gap-2">
            <Plus size={16} /> Create Another Wedding
          </Link>
        </div>
      );
    }

    const invited = weddings.filter((w) => w.role === "GUEST");
    return (
      <div className="mt-8 flex flex-wrap gap-3">
        {invited.length > 0 ? (
          <Link href={`/w/${invited[0].slug}`} className="btn-gold flex items-center gap-2">
            <HeartHandshake size={16} /> Open My Invitation
          </Link>
        ) : (
          <Link href="/why-gift" className="btn-gold flex items-center gap-2">
            <HeartHandshake size={16} /> Why Gift Sq.Ft.
          </Link>
        )}
        <Link href="/why-gift" className="btn border border-white/40 text-white hover:bg-white/10">
          How it works
        </Link>
      </div>
    );
  }

  return (
    <div className="mt-8 flex flex-wrap gap-3">
      <Link href="/login" className="btn-gold">
        Open my invitation
      </Link>
      <Link href="/admin/new" className="btn border border-white/40 text-white hover:bg-white/10">
        Create a wedding microsite
      </Link>
    </div>
  );
}
