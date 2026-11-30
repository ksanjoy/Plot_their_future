"use client";

import { useMutation, useQuery } from "@tanstack/react-query";
import { Gift, ShieldCheck } from "lucide-react";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { endpoints } from "@/lib/api";
import { formatInr } from "@/lib/format";
import type { RegistryState } from "@/lib/types";
import { errorMessage, Field, Modal } from "../ui";
import { RoomIcon } from "./floor-plan";

const RELATIONSHIPS = ["Family", "Cousin", "Uncle / Aunt", "Friend", "Colleague", "Neighbour", "Family friend"];

/** Converts an absolute web link from the API into an in-app path. */
export const toPath = (url: string) => {
  const u = new URL(url);
  return `${u.pathname}${u.search}`;
};

export function GiftSheet({
  open,
  onClose,
  slug,
  registry,
  initialRoom,
  defaultName,
  tableNumber,
  refLead,
}: {
  open: boolean;
  onClose: () => void;
  slug: string;
  registry: RegistryState;
  initialRoom?: string | null;
  defaultName?: string;
  tableNumber?: string | null;
  refLead?: string | null;
}) {
  const router = useRouter();
  const openRooms = registry.rooms.filter((r) => r.openSft > 0);
  const [roomKey, setRoomKey] = useState<string>(initialRoom ?? openRooms[0]?.key ?? "");
  const [units, setUnits] = useState<number>(registry.presetTiers[0] ?? 1);
  const [custom, setCustom] = useState("");
  const [donorName, setDonorName] = useState(defaultName ?? "");
  const [acceptedDisclaimer, setAcceptedDisclaimer] = useState(false);
  const [relationship, setRelationship] = useState("");
  const [blessing, setBlessing] = useState("");
  const [anonymous, setAnonymous] = useState(false);
  const [hideAmount, setHideAmount] = useState(false);
  const [mode, setMode] = useState<"SQFT" | "BRICK" | "AMOUNT">("SQFT");
  const [rupees, setRupees] = useState("");
  const disclaimer = useQuery({ queryKey: ["public-content"], queryFn: () => endpoints.content(), staleTime: 60_000 });

  const room = registry.rooms.find((r) => r.key === roomKey);
  const brickPrice = registry.pricePerBrickPaise ?? Math.round(registry.ratePerSftPaise / (registry.brickRatio || 10));
  const selectedUnits = custom ? Number.parseInt(custom, 10) || 0 : units;
  const amount =
    mode === "AMOUNT" ? Math.floor(Number(rupees) || 0) * 100 : mode === "BRICK" ? selectedUnits * brickPrice : selectedUnits * registry.ratePerSftPaise;
  const overRoom = mode === "SQFT" && room ? selectedUnits > room.openSft : false;

  const lock = useMutation({
    mutationFn: () =>
      endpoints.lockTiles({
        slug,
        roomKey,
        mode,
        units: mode === "AMOUNT" ? undefined : selectedUnits,
        amountPaise: mode === "AMOUNT" ? amount : undefined,
        donorName: donorName.trim() || undefined,
        relationship: relationship || undefined,
        blessing: blessing.trim() || undefined,
        anonymous,
        hideAmount,
        tableNumber: tableNumber || undefined,
        refLead: refLead || undefined,
      }),
    onSuccess: (res) => {
      if (res.links.checkoutUrl) router.push(toPath(res.links.checkoutUrl));
    },
  });

  return (
    <Modal open={open} onClose={onClose} title="Gift square feet" wide>
      {!openRooms.length ? (
        <p className="py-6 text-center font-serif text-lg text-maroon">Every square foot has been gifted. Thank you for your love!</p>
      ) : (
        <form
          className="space-y-5"
          onSubmit={(e) => {
            e.preventDefault();
            lock.mutate();
          }}
        >
          <div>
            <span className="label">1. Choose a room</span>
            <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
              {registry.rooms.map((r) => (
                <button
                  key={r.key}
                  type="button"
                  disabled={r.openSft <= 0}
                  onClick={() => setRoomKey(r.key)}
                  className={`flex items-center gap-2 rounded-xl border p-2.5 text-left text-sm transition disabled:opacity-40 ${
                    roomKey === r.key ? "border-maroon bg-maroon text-white" : "border-line bg-white hover:border-gold"
                  }`}
                >
                  <RoomIcon icon={r.icon} size={16} />
                  <span>
                    <span className="block font-semibold leading-tight">{r.name}</span>
                    <span className={`text-xs ${roomKey === r.key ? "text-white/80" : "text-muted"}`}>{r.openSft} sq.ft. open</span>
                  </span>
                </button>
              ))}
            </div>
          </div>

          <div>
            <span className="label">2. Square feet, bricks, or an amount</span>
            <div className="mb-2 flex gap-2">
              {(["SQFT", "BRICK", "AMOUNT"] as const).map((item) => (
                <button key={item} type="button" className={`chip ${mode === item ? "chip-active" : ""}`} onClick={() => setMode(item)}>
                  {item === "SQFT" ? "Sq.ft." : item === "BRICK" ? "Bricks" : "Amount"}
                </button>
              ))}
            </div>
            {mode === "AMOUNT" ? (
              <input className="input !w-40" type="number" min={1} placeholder="Rupees" value={rupees} onChange={(e) => setRupees(e.target.value)} aria-label="Gift amount in rupees" />
            ) : null}
            {mode !== "AMOUNT" && (
            <>
            <div className="flex flex-wrap gap-2">
              {registry.presetTiers.map((t) => (
                <button
                  key={t}
                  type="button"
                  onClick={() => {
                    setUnits(t);
                    setCustom("");
                  }}
                  className={`chip !px-4 !py-2 !text-sm ${!custom && units === t ? "chip-active" : ""}`}
                >
                  {t} {mode === "BRICK" ? "bricks" : "sq.ft."} • {formatInr(mode === "BRICK" ? t * brickPrice : t * registry.ratePerSftPaise)}
                </button>
              ))}
              <input
                className="input !w-32"
                type="number"
                min={1}
                max={500}
                placeholder="Custom"
                value={custom}
                onChange={(e) => setCustom(e.target.value)}
                aria-label="Custom square feet"
              />
            </div>
            {overRoom && room && <p className="mt-2 text-xs text-maroon">Only {room.openSft} sq.ft. are still open in the {room.name}.</p>}
            </>
            )}
          </div>

          <div className="grid gap-3 sm:grid-cols-2">
            <Field label="Your name on the gift">
              <input className="input" value={donorName} onChange={(e) => setDonorName(e.target.value)} maxLength={80} required={!anonymous} />
            </Field>
            <Field label="Relationship to the couple">
              <select className="input" value={relationship} onChange={(e) => setRelationship(e.target.value)}>
                <option value="">Select…</option>
                {RELATIONSHIPS.map((r) => (
                  <option key={r}>{r}</option>
                ))}
              </select>
            </Field>
          </div>
          <Field label="Your blessing (optional)" hint="Shown on the donor wall and the venue LED screen.">
            <textarea className="input min-h-20" value={blessing} onChange={(e) => setBlessing(e.target.value)} maxLength={500} />
          </Field>
          <label className="flex items-center gap-3 text-sm">
            <input type="checkbox" className="h-4 w-4 accent-maroon" checked={anonymous} onChange={(e) => setAnonymous(e.target.checked)} />
            Gift anonymously (shown as &ldquo;A Well-Wisher&rdquo;)
          </label>
          <label className="flex items-center gap-3 text-sm">
            <input type="checkbox" className="h-4 w-4 accent-maroon" checked={hideAmount} onChange={(e) => setHideAmount(e.target.checked)} />
            Hide the amount from other guests. The couple can still see it.
          </label>

          <div className="space-y-2.5 rounded-2xl border border-maroon/20 bg-ivory p-4 text-xs text-maroon">
            <p className="text-[10px] font-bold tracking-widest uppercase text-maroon/70">A Message from PlotTheirFuture</p>
            <p className="font-display text-sm font-bold text-maroon">Official Registry Notice &amp; Voluntary Gifting Disclaimer</p>
            <p className="leading-relaxed text-maroon/85">
              PlotTheirFuture is pleased to host this celebration registry on behalf of the couple and their families. We believe that an invited guest&apos;s presence, warmth, and blessings are always the greatest and most meaningful gifts. Gifting on this platform is completely voluntary, and invitees are under no obligation whatsoever.
            </p>
            <div className="grid gap-2 sm:grid-cols-3">
              <div className="rounded-xl border border-maroon/15 bg-white/75 p-2.5">
                <p className="font-bold">🌸 1. BLESSINGS FIRST</p>
                <p className="mt-0.5 text-[11px] text-maroon/80">Your presence at the celebrations is cherished above all material tokens.</p>
              </div>
              <div className="rounded-xl border border-maroon/15 bg-white/75 p-2.5">
                <p className="font-bold">🕊 2. ZERO OBLIGATION</p>
                <p className="mt-0.5 text-[11px] text-maroon/80">This registry is purely optional; every guest is welcomed with open arms.</p>
              </div>
              <div className="rounded-xl border border-maroon/15 bg-white/75 p-2.5">
                <p className="font-bold">🏡 3. MINDFUL GIFTING</p>
                <p className="mt-0.5 text-[11px] text-maroon/80">If you choose to gift, sponsor a square foot of their first home rather than boxed items.</p>
              </div>
            </div>
            <div className="rounded-xl border border-maroon/15 bg-white/80 p-3 text-[11px] leading-relaxed text-maroon/85">
              <p className="font-bold text-maroon">PLATFORM POLICY &amp; GIFTING DISCLOSURE</p>
              <p className="mt-1">• <b>Listed by PlotTheirFuture:</b> This digital registry is an optional alternative created to prevent redundant electronic appliances and misplaced cash envelopes, turning goodwill into lasting home equity.</p>
              <p className="mt-1">• <b>Absolute Free Will:</b> Participation is entirely at your discretion. Any voluntary contribution made on PlotTheirFuture.in is deposited directly into an RBI-regulated bank escrow account for home down payment and is 100% tax-exempt under Section 56(2)(x).</p>
              <p className="mt-1.5 font-serif italic font-semibold text-maroon">&ldquo;Empowering loved ones to lay the foundation for a lifetime of memories.&rdquo;</p>
              <p className="mt-0.5 text-[10px] text-maroon/65">Issued by PlotTheirFuture.in on behalf of the Celebrating Families</p>
            </div>
            <label className="flex items-start gap-2.5 pt-1 text-xs font-semibold text-maroon">
              <input
                type="checkbox"
                className="mt-0.5 h-4 w-4 accent-maroon"
                checked={acceptedDisclaimer}
                onChange={(e) => setAcceptedDisclaimer(e.target.checked)}
                required
              />
              <span>I acknowledge the Official Registry Notice &amp; Voluntary Gifting Disclaimer.</span>
            </label>
          </div>

          <div className="maroon-gradient flex flex-wrap items-center justify-between gap-3 rounded-2xl p-4 text-white">
            <div>
              <p className="text-xs tracking-widest text-gold-light uppercase">Your gift</p>
              <p className="font-display text-2xl font-bold">{formatInr(amount)}</p>
              <p className="text-xs text-white/75">
                {selectedUnits || 0} sq.ft. in the {room?.name ?? "—"} • reserved for {Math.round(registry.holdTtlSec / 60)} minutes while you pay
              </p>
            </div>
            <button className="btn-gold" disabled={lock.isPending || !acceptedDisclaimer || !room || overRoom || (mode === "AMOUNT" ? amount < 100 : selectedUnits < 1)}>
              <Gift size={16} /> {lock.isPending ? "Reserving…" : "Reserve & pay"}
            </button>
          </div>
          {lock.isError && <p className="text-sm text-maroon">{errorMessage(lock.error)}</p>}
        </form>
      )}
    </Modal>
  );
}
