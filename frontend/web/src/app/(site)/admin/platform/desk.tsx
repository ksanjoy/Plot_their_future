"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { Heart, MapPin, Plus, Search, Shield, Trash2, User as UserIcon } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { OsmLocationPicker } from "@/components/osm-location-picker";
import { RequireAuth } from "@/components/require-auth";
import { ArchitecturalFloorPlan } from "@/components/wedding/architectural-floor-plan";
import { errorMessage, Field } from "@/components/ui";
import { endpoints } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { formatInr } from "@/lib/format";

const TABS = ["Approvals", "Flats", "Users"] as const;

function Desk() {
  const { user } = useAuth();
  const [tab, setTab] = useState<(typeof TABS)[number]>("Approvals");
  if (user && !user.isPlatformAdmin) return <p className="p-10 text-sm text-muted">Platform admin only.</p>;
  return (
    <div className="mx-auto w-full max-w-6xl px-4 py-8">
      <h1 className="font-display text-3xl font-bold text-maroon">Platform desk</h1>
      <div className="mt-4 flex flex-wrap gap-2">
        {TABS.map((item) => (
          <button key={item} className={`chip ${tab === item ? "chip-active" : ""}`} onClick={() => setTab(item)}>
            {item}
          </button>
        ))}
      </div>
      <div className="mt-6">
        {tab === "Approvals" ? <Approvals /> : tab === "Flats" ? <Flats /> : <Users />}
      </div>
    </div>
  );
}

function Approvals() {
  const qc = useQueryClient();
  const [approvalFilter, setApprovalFilter] = useState<"ALL" | "PENDING" | "APPROVED">("ALL");
  const q = useQuery({ queryKey: ["approvals"], queryFn: () => endpoints.approvals("ALL") });
  const flatsQ = useQuery({ queryKey: ["admin-flats"], queryFn: () => endpoints.adminFlats() });
  const availableFlats = (flatsQ.data ?? []).filter((f) => f.status === "AVAILABLE");
  const [selectedFlats, setSelectedFlats] = useState<Record<string, string>>({});
  const [search, setSearch] = useState("");

  const decide = useMutation({
    mutationFn: (input: { id: string; decision: string; reason?: string; flatId?: string }) =>
      endpoints.decideApproval(input.id, { decision: input.decision, reason: input.reason, flatId: input.flatId }),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["approvals"] });
      void qc.invalidateQueries({ queryKey: ["admin-flats"] });
    },
  });

  const removeWedding = useMutation({
    mutationFn: (weddingId: string) => endpoints.deleteWedding(weddingId),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["approvals"] });
      void qc.invalidateQueries({ queryKey: ["admin-flats"] });
    },
  });

  const term = search.trim().toLowerCase();
  const filtered = (q.data ?? []).filter((row) => {
    if (approvalFilter === "PENDING" && row.approvalStatus !== "PENDING" && row.approvalStatus !== "CHANGES_REQUESTED") {
      return false;
    }
    if (approvalFilter === "APPROVED" && row.approvalStatus !== "APPROVED") {
      return false;
    }
    if (!term) return true;
    return [
      row.brideName,
      row.groomName,
      row.slug,
      row.city ?? "",
      row.contactMobile ?? "",
      row.registrant?.name ?? "",
      ...row.ceremonies.map((c) => `${c.title} ${c.venueName}`),
    ]
      .join(" ")
      .toLowerCase()
      .includes(term);
  });

  const allCount = q.data?.length ?? 0;
  const pendingCount = (q.data ?? []).filter((r) => r.approvalStatus === "PENDING" || r.approvalStatus === "CHANGES_REQUESTED").length;
  const approvedCount = (q.data ?? []).filter((r) => r.approvalStatus === "APPROVED").length;

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex flex-wrap gap-2">
          <button
            type="button"
            className={`chip ${approvalFilter === "ALL" ? "chip-active" : ""}`}
            onClick={() => setApprovalFilter("ALL")}
          >
            All Registrations ({allCount})
          </button>
          <button
            type="button"
            className={`chip ${approvalFilter === "PENDING" ? "chip-active" : ""}`}
            onClick={() => setApprovalFilter("PENDING")}
          >
            Pending Approvals ({pendingCount})
          </button>
          <button
            type="button"
            className={`chip ${approvalFilter === "APPROVED" ? "chip-active" : ""}`}
            onClick={() => setApprovalFilter("APPROVED")}
          >
            Approved Weddings ({approvedCount})
          </button>
        </div>
        <Link href="/register" className="btn-primary flex items-center gap-1.5 !py-1.5 text-xs">
          <Plus size={14} /> Register a Wedding
        </Link>
      </div>

      <div className="relative">
        <Search className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-maroon/50" />
        <input
          className="input pl-9"
          placeholder="Search registrations by couple name, city, phone, slug, or venue…"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
        />
      </div>
      {filtered.map((row) => {
        const assignedFlatId = selectedFlats[row.id] ?? "";
        const isCardPdf = row.cardImageUrl?.toLowerCase().endsWith(".pdf");
        return (
          <article key={row.id} className="card space-y-4 p-5">
            <div className="flex flex-wrap items-start justify-between gap-3">
              <div>
                <p className="font-display text-xl font-bold text-maroon">
                  {row.brideName} &amp; {row.groomName}
                </p>
                <p className="text-xs text-muted">
                  Slug: <span className="font-mono">{row.slug}</span> • Status: <b>{row.approvalStatus}</b>
                  {row.city ? ` • City: ${row.city}` : ""}
                  {row.contactMobile ? ` • Mobile: ${row.contactMobile}` : ""}
                </p>
                {row.createdAt && (
                  <p className="mt-0.5 text-[11px] text-muted/80">
                    Submitted: {new Date(row.createdAt).toLocaleString()}
                  </p>
                )}
              </div>
              <span className="rounded-full border border-maroon/25 bg-gold/25 px-3 py-1 text-[11px] font-bold uppercase text-maroon">
                {row.approvalStatus}
              </span>
            </div>

            {row.approvalNote && (
              <div className="rounded-xl border border-maroon/25 bg-gold/15 p-3 text-xs text-maroon">
                <b>Previous Admin Note:</b> {row.approvalNote}
              </div>
            )}

            {row.welcomeNote && (
              <div className="rounded-xl border border-maroon/15 bg-white/60 p-3">
                <p className="label">Couple Story / Welcome Note</p>
                <p className="mt-1 text-sm text-maroon">{row.welcomeNote}</p>
              </div>
            )}

            {(row.cardImageUrl || row.coverPhotoUrl || row.videoInviteUrl) && (
              <div className="grid gap-3 sm:grid-cols-3">
                {row.cardImageUrl && (
                  <div className="rounded-xl border border-maroon/15 bg-white/60 p-3">
                    <p className="label">Wedding Invitation</p>
                    {isCardPdf ? (
                      <a href={row.cardImageUrl} target="_blank" rel="noreferrer" className="btn-ghost mt-2 w-full !py-1.5 text-xs">
                        Open PDF Invitation
                      </a>
                    ) : (
                      <a href={row.cardImageUrl} target="_blank" rel="noreferrer" className="mt-2 block">
                        <img src={row.cardImageUrl} alt="Invitation card" className="h-36 w-full rounded-lg border border-maroon/15 object-cover" />
                      </a>
                    )}
                  </div>
                )}
                {row.coverPhotoUrl && (
                  <div className="rounded-xl border border-maroon/15 bg-white/60 p-3">
                    <p className="label">Couple Cover Photo</p>
                    <a href={row.coverPhotoUrl} target="_blank" rel="noreferrer" className="mt-2 block">
                      <img src={row.coverPhotoUrl} alt="Couple cover" className="h-36 w-full rounded-lg border border-maroon/15 object-cover" />
                    </a>
                  </div>
                )}
                {row.videoInviteUrl && (
                  <div className="rounded-xl border border-maroon/15 bg-white/60 p-3">
                    <p className="label">Wedding Video</p>
                    <video src={row.videoInviteUrl} controls className="mt-2 h-36 w-full rounded-lg border border-maroon/15 bg-black" />
                  </div>
                )}
              </div>
            )}

            <div className="space-y-2">
              <p className="label">Ceremonies ({row.ceremonies.length})</p>
              <div className="grid gap-2.5 sm:grid-cols-2">
                {row.ceremonies.map((c) => {
                  const imgs = c.images?.length ? c.images : c.coverImageUrl ? [c.coverImageUrl] : [];
                  return (
                    <div key={c.id} className="rounded-xl border border-maroon/15 bg-white/70 p-3 text-xs">
                      <p className="font-semibold text-maroon">{c.title}</p>
                      <p className="text-muted">{new Date(c.startsAt).toLocaleString()}</p>
                      <p className="mt-1 font-medium text-maroon">{c.venueName}</p>
                      {c.venueAddress && <p className="text-muted">{c.venueAddress}</p>}
                      {c.venueLat != null && c.venueLng != null && (
                        <p className="mt-0.5 text-[11px] text-muted">
                          Coordinates: {c.venueLat.toFixed(5)}, {c.venueLng.toFixed(5)}
                        </p>
                      )}
                      {c.venueMapsUrl && (
                        <a href={c.venueMapsUrl} target="_blank" rel="noreferrer" className="mt-1 inline-block font-semibold text-maroon underline">
                          Open Location on Map
                        </a>
                      )}
                      {c.dressCode && <p className="mt-1 text-muted">Dress code: {c.dressCode}</p>}
                      {c.description && <p className="mt-1 text-muted">{c.description}</p>}
                      {imgs.length > 0 && (
                        <div className="mt-2 flex flex-wrap gap-1.5">
                          {imgs.map((img) => (
                            <a key={img} href={img} target="_blank" rel="noreferrer">
                              <img src={img} alt={c.title} className="h-12 w-12 rounded-lg border border-maroon/15 object-cover" />
                            </a>
                          ))}
                        </div>
                      )}
                    </div>
                  );
                })}
              </div>
            </div>

            {row.registrant && (
              <div className="flex flex-wrap items-center gap-3 text-xs">
                <span>
                  Registrant: <b>{row.registrant.name || "Couple"}</b> ({row.registrant.phone})
                </span>
                <a className="text-maroon underline" href={`tel:${row.registrant.phone}`}>Call</a>
                <a className="text-maroon underline" href={`https://wa.me/${row.registrant.phone.replace(/\D/g, "")}`} target="_blank" rel="noreferrer">WhatsApp</a>
              </div>
            )}

            {row.approvalStatus === "APPROVED" ? (
              <div className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-gold/40 bg-gold/15 p-3.5 text-xs text-maroon">
                <div>
                  <p className="font-semibold text-sm">
                    🏠 Allocated Flat: {row.flat ? `${row.flat.name} (${row.flat.location}) — ${row.flat.totalSft} sq.ft.` : "Custom Flat Layout"}
                  </p>
                  <p className="text-muted mt-0.5">Status: Approved &amp; Live on Platform</p>
                </div>
                <div className="flex flex-wrap items-center gap-2">
                  <Link href={`/w/${row.slug}`} target="_blank" className="btn-ghost !py-1 text-xs">
                    View Microsite
                  </Link>
                  <Link href={`/admin/${row.slug}`} className="btn-primary !py-1 text-xs">
                    Open Console
                  </Link>
                  <button
                    type="button"
                    className="btn-ghost !py-1 text-xs text-red-700 hover:bg-red-50 hover:border-red-300"
                    disabled={removeWedding.isPending}
                    onClick={() => {
                      if (
                        window.confirm(
                          `Permanently delete approved wedding "${row.brideName} & ${row.groomName}" (${row.slug})?\n\nThis will remove the celebration, its guest registry, and release any allocated flat back to available inventory. This action cannot be undone.`
                        )
                      ) {
                        removeWedding.mutate(row.id);
                      }
                    }}
                  >
                    {removeWedding.isPending ? "Deleting…" : "Delete Wedding"}
                  </button>
                </div>
              </div>
            ) : (
              <>
                <div className="rounded-xl border border-maroon/15 bg-white/60 p-3">
                  <label className="label">Assign Flat for Registry *</label>
                  <select
                    className="input mt-1"
                    value={assignedFlatId}
                    onChange={(e) => setSelectedFlats((prev) => ({ ...prev, [row.id]: e.target.value }))}
                  >
                    <option value="">-- Select a flat to assign --</option>
                    {availableFlats.map((flat) => (
                      <option key={flat.id} value={flat.id}>
                        {flat.name} ({flat.location}) — {flat.totalSft} sq.ft. • {formatInr(flat.pricePerSftPaise)}/sq.ft.
                      </option>
                    ))}
                    {!availableFlats.length && (
                      <option value="" disabled>No available flats — register one in the Flats tab</option>
                    )}
                  </select>
                  {!assignedFlatId && (
                    <p className="mt-1 text-[11px] text-maroon/70">
                      Please select an available flat before approving.
                    </p>
                  )}
                </div>

                <div className="flex flex-wrap gap-2">
                  <button
                    className="btn-primary !py-1.5"
                    disabled={decide.isPending || !assignedFlatId}
                    onClick={() => decide.mutate({ id: row.id, decision: "APPROVED", flatId: assignedFlatId })}
                  >
                    Assign Flat &amp; Approve
                  </button>
                  <button
                    className="btn-ghost !py-1.5"
                    disabled={decide.isPending}
                    onClick={() => decide.mutate({ id: row.id, decision: "CHANGES_REQUESTED", reason: prompt("What should change?") || "Please update the details" })}
                  >
                    Request changes
                  </button>
                  <button
                    className="btn-ghost !py-1.5"
                    disabled={decide.isPending}
                    onClick={() => decide.mutate({ id: row.id, decision: "REJECTED", reason: prompt("Reason?") || "Not approved" })}
                  >
                    Reject
                  </button>
                  <button
                    className="btn-ghost !py-1.5 text-red-700 hover:bg-red-50 hover:border-red-300"
                    disabled={removeWedding.isPending || decide.isPending}
                    onClick={() => {
                      if (
                        window.confirm(
                          `Permanently delete registration for "${row.brideName} & ${row.groomName}" (${row.slug})? This action cannot be undone.`
                        )
                      ) {
                        removeWedding.mutate(row.id);
                      }
                    }}
                  >
                    {removeWedding.isPending ? "Deleting…" : "Delete"}
                  </button>
                </div>
              </>
            )}
          </article>
        );
      })}
      {q.isSuccess && !filtered.length && (
        <div className="card space-y-3 p-8 text-center">
          <p className="font-semibold text-maroon">
            {term ? "No matching registrations found." : "No registrations waiting for approval."}
          </p>
          <p className="mx-auto max-w-md text-xs text-muted">
            Couples submit their wedding invitation and ceremonies using the registration wizard, or you can register a celebration directly.
          </p>
          <div className="pt-1">
            <Link href="/register" className="btn-primary inline-flex items-center gap-1.5 !py-2 text-xs">
              <Plus size={14} /> Register a Wedding
            </Link>
          </div>
        </div>
      )}
      {decide.isError && <p className="text-sm text-maroon">{errorMessage(decide.error)}</p>}
    </div>
  );
}

interface AreaDraft {
  id: string;
  name: string;
  sft: number;
  icon: string;
}

const FLAT_TYPE_PRESETS = ["1 BHK", "2 BHK", "2.5 BHK", "3 BHK", "4 BHK", "Villa"];

const AREA_PRESETS = [
  { label: "Living Room", sft: 350, icon: "weekend" },
  { label: "Master Bedroom", sft: 240, icon: "king_bed" },
  { label: "Bedroom", sft: 180, icon: "single_bed" },
  { label: "Kitchen & Dining", sft: 160, icon: "kitchen" },
  { label: "Bathroom", sft: 60, icon: "bathtub" },
  { label: "Balcony", sft: 80, icon: "balcony" },
  { label: "Parking Area", sft: 140, icon: "local_parking" },
  { label: "Utility / Pooja", sft: 60, icon: "home" },
];

function computeLayoutBoxes(areas: AreaDraft[]) {
  const rows: AreaDraft[][] = [];
  for (let i = 0; i < areas.length; i += 2) {
    rows.push(areas.slice(i, i + 2));
  }
  const rowCount = Math.max(1, rows.length);
  const h = Math.max(10, Math.floor(100 / rowCount));
  const result: Array<AreaDraft & { x: number; y: number; w: number; h: number }> = [];
  rows.forEach((row, rIdx) => {
    const rowSum = row.reduce((s, a) => s + Math.max(1, a.sft), 0);
    let cursorX = 0;
    row.forEach((area, cIdx) => {
      const w =
        row.length === 1
          ? 100
          : cIdx === row.length - 1
            ? Math.max(10, 100 - cursorX)
            : Math.max(20, Math.min(80, Math.round((Math.max(1, area.sft) / rowSum) * 100)));
      result.push({
        ...area,
        x: cursorX,
        y: rIdx * h,
        w,
        h,
      });
      cursorX += w;
    });
  });
  return result;
}

function Flats() {
  const qc = useQueryClient();
  const q = useQuery({ queryKey: ["admin-flats"], queryFn: () => endpoints.adminFlats() });
  const [name, setName] = useState("");
  const [projectName, setProjectName] = useState("");
  const [location, setLocation] = useState("");
  const [locationLat, setLocationLat] = useState<number | undefined>(undefined);
  const [locationLng, setLocationLng] = useState<number | undefined>(undefined);
  const [locationMapsUrl, setLocationMapsUrl] = useState<string | undefined>(undefined);
  const [showMap, setShowMap] = useState(false);
  const [editingFlatId, setEditingFlatId] = useState<string | null>(null);
  const [flatType, setFlatType] = useState("2 BHK");
  const [flatStatus, setFlatStatus] = useState<"AVAILABLE" | "RESERVED">("AVAILABLE");
  const [flatFilter, setFlatFilter] = useState<"ALL" | "AVAILABLE" | "RESERVED">("ALL");
  const [flatSearch, setFlatSearch] = useState("");
  const [pricePerSft, setPricePerSft] = useState(4500);
  const [brickRatio, setBrickRatio] = useState(10);
  const [customTarget, setCustomTarget] = useState<number | null>(null);

  const release = useMutation({
    mutationFn: (flatId: string) => endpoints.releaseFlat(flatId),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["admin-flats"] });
    },
  });

  const removeFlat = useMutation({
    mutationFn: (flatId: string) => endpoints.deleteFlat(flatId),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["admin-flats"] });
      void qc.invalidateQueries({ queryKey: ["approvals"] });
      resetForm();
    },
  });
  const [areas, setAreas] = useState<AreaDraft[]>([
    { id: "a1", name: "Living Room", sft: 350, icon: "weekend" },
    { id: "a2", name: "Master Bedroom", sft: 240, icon: "king_bed" },
    { id: "a3", name: "Kitchen & Dining", sft: 160, icon: "kitchen" },
    { id: "a4", name: "Bathroom 1", sft: 60, icon: "bathtub" },
    { id: "a5", name: "Balcony", sft: 80, icon: "balcony" },
    { id: "a6", name: "Parking Area", sft: 140, icon: "local_parking" },
  ]);

  const totalCount = q.data?.length ?? 0;
  const availableCount = (q.data ?? []).filter((f) => f.status === "AVAILABLE").length;
  const reservedCount = (q.data ?? []).filter((f) => f.status === "RESERVED").length;

  const totalSft = areas.reduce((sum, a) => sum + (Number(a.sft) || 0), 0);
  const totalValue = totalSft * pricePerSft;
  const targetAmount = customTarget ?? totalValue;
  const pricePerBrick = brickRatio > 0 ? pricePerSft / brickRatio : 0;
  const layoutBoxes = computeLayoutBoxes(areas);

  function addPresetArea(preset: { label: string; sft: number; icon: string }) {
    const existingCount = areas.filter((a) => a.name.toLowerCase().startsWith(preset.label.toLowerCase())).length;
    const label = existingCount > 0 ? `${preset.label} ${existingCount + 1}` : preset.label;
    setAreas((prev) => [
      ...prev,
      { id: `${Date.now()}-${Math.random().toString(36).slice(2, 6)}`, name: label, sft: preset.sft, icon: preset.icon },
    ]);
  }

  function resetForm() {
    setEditingFlatId(null);
    setName("");
    setProjectName("");
    setLocation("");
    setLocationLat(undefined);
    setLocationLng(undefined);
    setLocationMapsUrl(undefined);
    setFlatType("2 BHK");
    setFlatStatus("AVAILABLE");
    setPricePerSft(4500);
    setBrickRatio(10);
    setCustomTarget(null);
    setAreas([
      { id: "a1", name: "Living Room", sft: 350, icon: "weekend" },
      { id: "a2", name: "Master Bedroom", sft: 240, icon: "king_bed" },
      { id: "a3", name: "Kitchen & Dining", sft: 160, icon: "kitchen" },
      { id: "a4", name: "Bathroom 1", sft: 60, icon: "bathtub" },
      { id: "a5", name: "Balcony", sft: 80, icon: "balcony" },
      { id: "a6", name: "Parking Area", sft: 140, icon: "local_parking" },
    ]);
  }

  function loadFlatForEdit(flat: NonNullable<typeof q.data>[number]) {
    setEditingFlatId(flat.id);
    setName(flat.name);
    setProjectName(flat.projectName ?? "");
    setLocation(flat.location);
    setLocationLat(flat.locationLat ?? undefined);
    setLocationLng(flat.locationLng ?? undefined);
    setLocationMapsUrl(flat.locationMapsUrl ?? undefined);
    setFlatType(flat.flatType);
    setFlatStatus(flat.status === "AVAILABLE" ? "AVAILABLE" : "RESERVED");
    setPricePerSft(Math.max(1, Math.round(flat.pricePerSftPaise / 100)));
    setBrickRatio(Math.max(1, flat.brickRatio || 10));
    setCustomTarget(Math.max(1, Math.round(flat.targetAmountPaise / 100)));
    setAreas(
      flat.areas.length > 0
        ? flat.areas.map((a) => ({ id: a.id, name: a.name, sft: a.sft, icon: a.icon ?? "home" }))
        : [{ id: "a1", name: "Living Room", sft: flat.totalSft || 400, icon: "weekend" }],
    );
  }

  const create = useMutation({
    mutationFn: () => {
      const isReserved = q.data?.find((f) => f.id === editingFlatId)?.status === "RESERVED";
      const payload: Record<string, unknown> = {
        name: name.trim(),
        projectName: projectName.trim() || undefined,
        location: location.trim(),
        locationLat,
        locationLng,
        locationMapsUrl,
        flatType: flatType.trim(),
        status: flatStatus,
        pricePerSft,
        brickRatio,
        targetAmount: Math.max(1, targetAmount),
      };
      if (!isReserved) {
        payload.areas = layoutBoxes.map((a) => ({
          name: a.name.trim(),
          sft: Math.max(1, Math.round(a.sft)),
          icon: a.icon,
          x: a.x,
          y: a.y,
          w: a.w,
          h: a.h,
        }));
      }
      return editingFlatId ? endpoints.updateFlat(editingFlatId, payload) : endpoints.createFlat(payload);
    },
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ["admin-flats"] });
      resetForm();
    },
  });

  return (
    <div className="grid gap-6 lg:grid-cols-[1.2fr_0.8fr]">
      <form
        className="card space-y-5 p-5"
        onSubmit={(e) => {
          e.preventDefault();
          if (areas.length === 0) return;
          create.mutate();
        }}
      >
        <div className="flex items-start justify-between gap-2">
          <div>
            <h2 className="font-display text-lg font-bold text-maroon">
              {editingFlatId ? "Edit Flat & Layout" : "Register a Flat"}
            </h2>
            <p className="text-xs text-muted">Configure the flat details, map location, rooms/areas, and sq.ft. / brick pricing.</p>
          </div>
          {editingFlatId && (
            <div className="flex items-center gap-1.5">
              <button
                type="button"
                className="btn-ghost !py-1 text-xs text-red-700 hover:bg-red-50 hover:border-red-300"
                disabled={removeFlat.isPending}
                onClick={() => {
                  if (
                    window.confirm(
                      `Permanently delete flat "${name || "this flat"}"?\n\nThis will remove the flat and its room layout.`
                    )
                  ) {
                    removeFlat.mutate(editingFlatId);
                  }
                }}
              >
                {removeFlat.isPending ? "Deleting…" : "Delete Flat"}
              </button>
              <button type="button" onClick={resetForm} className="btn-ghost !py-1 text-xs">
                Cancel Edit
              </button>
            </div>
          )}
        </div>

        <div className="grid gap-3 sm:grid-cols-2">
          <Field label="Flat Name *">
            <input className="input" value={name} onChange={(e) => setName(e.target.value)} placeholder="e.g. Tower B - Unit 1402" required />
          </Field>
          <Field label="Project / Community Name">
            <input className="input" value={projectName} onChange={(e) => setProjectName(e.target.value)} placeholder="e.g. Prestige High Fields" />
          </Field>
        </div>

        <Field label="Flat Location / Address *">
          <div className="flex gap-2">
            <input
              className="input flex-1"
              value={location}
              onChange={(e) => setLocation(e.target.value)}
              placeholder="Pick on map or enter full address"
              required
            />
            <button type="button" onClick={() => setShowMap(true)} className="btn-ghost shrink-0 !py-2 text-xs">
              <MapPin size={15} /> Pick on Map
            </button>
          </div>
        </Field>

        <div className="grid gap-3 sm:grid-cols-2">
          <div>
            <label className="label">Flat Type (select or edit) *</label>
            <div className="mt-1 flex flex-wrap gap-1.5">
              {FLAT_TYPE_PRESETS.map((preset) => (
                <button
                  key={preset}
                  type="button"
                  onClick={() => setFlatType(preset)}
                  className={`chip ${flatType === preset ? "chip-active" : ""}`}
                >
                  {preset}
                </button>
              ))}
            </div>
            <input className="input mt-2" value={flatType} onChange={(e) => setFlatType(e.target.value)} placeholder="e.g. 3 BHK Luxury" required />
          </div>

          <div>
            <label className="label">Flat Availability Status *</label>
            <div className="mt-1 flex gap-2">
              <button
                type="button"
                className={`chip flex-1 justify-center text-xs ${flatStatus === "AVAILABLE" ? "chip-active" : ""}`}
                onClick={() => setFlatStatus("AVAILABLE")}
              >
                Registered &amp; Available
              </button>
              <button
                type="button"
                className={`chip flex-1 justify-center text-xs ${flatStatus === "RESERVED" ? "chip-active" : ""}`}
                onClick={() => setFlatStatus("RESERVED")}
              >
                Approved &amp; Reserved
              </button>
            </div>
            <p className="mt-2 text-[11px] text-muted">
              {flatStatus === "AVAILABLE"
                ? "Available flats can be selected and assigned to couples in Approvals."
                : "Reserved flats are locked for an approved celebration registry."}
            </p>
          </div>
        </div>

        {/* Rooms & Areas Builder */}
        <div className="space-y-3 rounded-2xl border border-maroon/20 bg-white/60 p-4">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div>
              <p className="font-display text-sm font-bold text-maroon">Rooms &amp; Areas Breakdown</p>
              <p className="text-[11px] text-muted">Add living rooms, bedrooms, bathrooms, kitchen, balcony, parking, etc.</p>
            </div>
            <span className="rounded-full bg-maroon px-3 py-1 text-xs font-bold text-ivory">
              Total: {totalSft} sq.ft.
            </span>
          </div>

          <div className="flex flex-wrap gap-1.5">
            {AREA_PRESETS.map((p) => (
              <button key={p.label} type="button" onClick={() => addPresetArea(p)} className="chip text-[11px] hover:bg-gold/30">
                <Plus size={12} /> {p.label}
              </button>
            ))}
            <button
              type="button"
              onClick={() => addPresetArea({ label: "Custom Area", sft: 100, icon: "home" })}
              className="chip chip-active text-[11px]"
            >
              <Plus size={12} /> Custom Area
            </button>
          </div>

          <div className="space-y-2">
            {areas.map((area, idx) => (
              <div key={area.id} className="flex items-center gap-2 rounded-xl border border-maroon/15 bg-ivory/70 p-2">
                <input
                  className="input flex-1 !py-1.5 text-xs"
                  value={area.name}
                  onChange={(e) =>
                    setAreas((prev) => prev.map((a, i) => (i === idx ? { ...a, name: e.target.value } : a)))
                  }
                  placeholder="Room / Area name"
                  required
                />
                <div className="flex items-center gap-1">
                  <input
                    className="input w-24 !py-1.5 text-right text-xs"
                    type="number"
                    min={1}
                    max={5000}
                    value={area.sft}
                    onChange={(e) =>
                      setAreas((prev) => prev.map((a, i) => (i === idx ? { ...a, sft: Math.max(1, Number(e.target.value) || 1) } : a)))
                    }
                    required
                  />
                  <span className="text-[11px] font-medium text-muted">sq.ft.</span>
                </div>
                <button
                  type="button"
                  disabled={areas.length <= 1}
                  onClick={() => setAreas((prev) => prev.filter((_, i) => i !== idx))}
                  className="rounded-lg p-1.5 text-maroon hover:bg-maroon/10 disabled:opacity-30"
                  title="Remove area"
                >
                  <Trash2 size={14} />
                </button>
              </div>
            ))}
          </div>

          {/* Live Floor Plan Layout Preview */}
          <ArchitecturalFloorPlan
            title="Live Floor Plan Visualizer"
            subtitle="Preview of how rooms & square feet will appear to guests"
            rooms={layoutBoxes.map((b) => ({
              key: b.id,
              name: b.name,
              sft: b.sft,
              fundedSft: 0,
            }))}
          />
        </div>

        {/* Pricing & Brick Ratio */}
        <div className="grid gap-3 sm:grid-cols-3">
          <Field label="Price / sq.ft. (₹) *">
            <input
              className="input"
              type="number"
              min={1}
              value={pricePerSft}
              onChange={(e) => setPricePerSft(Math.max(1, Number(e.target.value) || 1))}
              required
            />
          </Field>
          <Field label="Bricks = 1 sq.ft. *">
            <input
              className="input"
              type="number"
              min={1}
              max={100}
              value={brickRatio}
              onChange={(e) => setBrickRatio(Math.max(1, Number(e.target.value) || 1))}
              required
            />
          </Field>
          <Field label="Target Amount (₹)">
            <input
              className="input"
              type="number"
              min={1}
              value={targetAmount}
              onChange={(e) => setCustomTarget(Math.max(1, Number(e.target.value) || 1))}
            />
          </Field>
        </div>

        <div className="grid grid-cols-3 gap-2 rounded-xl border border-maroon/20 bg-gold/15 p-3 text-center text-xs">
          <div>
            <p className="text-muted">Total Sq.Ft.</p>
            <p className="font-display text-sm font-bold text-maroon">{totalSft.toLocaleString("en-IN")} sq.ft.</p>
          </div>
          <div>
            <p className="text-muted">Price per Brick</p>
            <p className="font-display text-sm font-bold text-maroon">₹{pricePerBrick.toLocaleString("en-IN", { maximumFractionDigits: 2 })}</p>
          </div>
          <div>
            <p className="text-muted">Total Flat Value</p>
            <p className="font-display text-sm font-bold text-maroon">₹{totalValue.toLocaleString("en-IN")}</p>
          </div>
        </div>

        {create.isError && <p className="text-sm text-maroon">{errorMessage(create.error)}</p>}
        <button className="btn-primary w-full" disabled={create.isPending || areas.length === 0}>
          {create.isPending
            ? editingFlatId
              ? "Saving Changes…"
              : "Registering Flat…"
            : editingFlatId
              ? "Save Flat Changes"
              : "Register Flat"}
        </button>
      </form>

      <div className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h3 className="font-display text-base font-bold text-maroon">
            Flats Registry ({totalCount})
          </h3>
        </div>

        {/* Filter Pills */}
        <div className="flex flex-wrap gap-1.5">
          <button
            type="button"
            className={`chip ${flatFilter === "ALL" ? "chip-active" : ""}`}
            onClick={() => setFlatFilter("ALL")}
          >
            All Flats ({totalCount})
          </button>
          <button
            type="button"
            className={`chip ${flatFilter === "AVAILABLE" ? "chip-active" : ""}`}
            onClick={() => setFlatFilter("AVAILABLE")}
          >
            Registered &amp; Available ({availableCount})
          </button>
          <button
            type="button"
            className={`chip ${flatFilter === "RESERVED" ? "chip-active" : ""}`}
            onClick={() => setFlatFilter("RESERVED")}
          >
            Approved &amp; Reserved ({reservedCount})
          </button>
        </div>

        <div className="relative">
          <Search className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-maroon/50" />
          <input
            className="input pl-9"
            placeholder="Search flats by name, location, type, or status…"
            value={flatSearch}
            onChange={(e) => setFlatSearch(e.target.value)}
          />
        </div>

        <ul className="space-y-3">
          {(q.data ?? [])
            .filter((flat) => {
              if (flatFilter === "AVAILABLE" && flat.status !== "AVAILABLE") return false;
              if (flatFilter === "RESERVED" && flat.status !== "RESERVED") return false;
              const t = flatSearch.trim().toLowerCase();
              if (!t) return true;
              return `${flat.name} ${flat.projectName ?? ""} ${flat.location} ${flat.flatType} ${flat.status} ${flat.reservedWedding?.brideName ?? ""} ${flat.reservedWedding?.groomName ?? ""}`
                .toLowerCase()
                .includes(t);
            })
            .map((flat) => {
              const perBrick = flat.brickRatio > 0 ? flat.pricePerSftPaise / flat.brickRatio : 0;
              const isSelected = editingFlatId === flat.id;
              const flatBoxes = computeLayoutBoxes(
                flat.areas.map((a) => ({ id: a.id, name: a.name, sft: a.sft, icon: a.icon ?? "home" })),
              );
              const isReserved = flat.status === "RESERVED";
              return (
                <li
                  key={flat.id}
                  onClick={() => loadFlatForEdit(flat)}
                  className={`card cursor-pointer space-y-3 p-4 text-sm transition hover:border-maroon ${
                    isSelected ? "border-2 border-maroon bg-gold/10" : ""
                  }`}
                >
                  <div className="flex items-start justify-between gap-2">
                    <div>
                      <p className="font-semibold text-maroon text-base">{flat.name}</p>
                      <p className="text-xs text-muted">
                        {flat.flatType} • {flat.location}
                        {flat.projectName ? ` • Project: ${flat.projectName}` : ""}
                      </p>
                    </div>
                    <div className="flex items-center gap-1.5 shrink-0">
                      {isReserved ? (
                        <span className="rounded-full border border-amber-600/30 bg-amber-50 px-2.5 py-0.5 text-[10px] font-bold uppercase text-amber-800">
                          Approved &amp; Reserved
                        </span>
                      ) : (
                        <span className="rounded-full border border-emerald-600/30 bg-emerald-50 px-2.5 py-0.5 text-[10px] font-bold uppercase text-emerald-800">
                          Registered &amp; Available
                        </span>
                      )}
                      <span className="text-[11px] font-semibold text-maroon underline">
                        {isSelected ? "Editing" : "Edit"}
                      </span>
                      <button
                        type="button"
                        className="rounded p-1 text-muted hover:text-red-700 hover:bg-red-50"
                        title="Delete flat"
                        disabled={removeFlat.isPending}
                        onClick={(e) => {
                          e.stopPropagation();
                          if (
                            window.confirm(
                              `Permanently delete flat "${flat.name}"?\n\nThis will remove the flat and its room layout.`
                            )
                          ) {
                            removeFlat.mutate(flat.id);
                          }
                        }}
                      >
                        <Trash2 size={14} />
                      </button>
                    </div>
                  </div>

                  <p className="text-xs font-medium text-maroon">
                    {flat.totalSft} sq.ft. • {formatInr(flat.pricePerSftPaise)} / sq.ft. • {flat.brickRatio} bricks = 1 sq.ft. ({formatInr(perBrick)}/brick)
                  </p>

                  {isReserved && (
                    <div
                      className="rounded-xl border border-gold/40 bg-gold/15 p-3 text-xs text-maroon space-y-2"
                      onClick={(e) => e.stopPropagation()}
                    >
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div>
                          <p className="font-semibold text-sm">
                            💍 Assigned Celebration: {flat.reservedWedding ? `${flat.reservedWedding.brideName} & ${flat.reservedWedding.groomName}` : "Approved Wedding"}
                          </p>
                          {flat.reservedWedding?.slug && (
                            <p className="text-[11px] text-muted mt-0.5">
                              Slug: <span className="font-mono">{flat.reservedWedding.slug}</span>
                              {flat.reservedWedding.city ? ` • ${flat.reservedWedding.city}` : ""}
                            </p>
                          )}
                        </div>
                        <div className="flex items-center gap-2">
                          {flat.reservedWedding?.slug && (
                            <Link
                              href={`/w/${flat.reservedWedding.slug}`}
                              target="_blank"
                              className="btn-ghost !py-1 text-xs"
                            >
                              View Microsite
                            </Link>
                          )}
                          <button
                            type="button"
                            className="btn-ghost !py-1 text-xs text-maroon hover:border-maroon/30"
                            disabled={release.isPending}
                            onClick={() => {
                              const coupleName = flat.reservedWedding ? `${flat.reservedWedding.brideName} & ${flat.reservedWedding.groomName}` : "assigned celebration";
                              if (window.confirm(`Release "${flat.name}" from ${coupleName}? It will become available for assignment again.`)) {
                                release.mutate(flat.id);
                              }
                            }}
                          >
                            {release.isPending ? "Releasing…" : "Release Flat"}
                          </button>
                          <button
                            type="button"
                            className="btn-ghost !py-1 text-xs text-red-700 hover:bg-red-50 hover:border-red-300"
                            disabled={removeFlat.isPending}
                            onClick={() => {
                              const coupleName = flat.reservedWedding ? `${flat.reservedWedding.brideName} & ${flat.reservedWedding.groomName}` : "an approved celebration";
                              if (window.confirm(`Permanently delete flat "${flat.name}"? It is currently reserved for ${coupleName}.\n\nThis will remove the flat and unbind the celebration.`)) {
                                removeFlat.mutate(flat.id);
                              }
                            }}
                          >
                            {removeFlat.isPending ? "Deleting…" : "Delete Flat"}
                          </button>
                        </div>
                      </div>
                    </div>
                  )}

                  {!isReserved && (
                    <div className="flex items-center justify-between rounded-xl border border-emerald-500/20 bg-emerald-50/50 p-2 text-xs text-emerald-900">
                      <span className="flex items-center gap-1.5 font-medium">
                        <span>✨</span> Ready for assignment to pending wedding registrations in Approvals.
                      </span>
                      <div className="flex items-center gap-2">
                        <span className="font-bold text-[10px] uppercase tracking-wide text-emerald-700">Available</span>
                        <button
                          type="button"
                          className="btn-ghost !py-0.5 !px-2 text-[11px] text-red-700 hover:bg-red-50 hover:border-red-300"
                          disabled={removeFlat.isPending}
                          onClick={(e) => {
                            e.stopPropagation();
                            if (window.confirm(`Permanently delete flat "${flat.name}"?\n\nThis will remove the flat and its room layout.`)) {
                              removeFlat.mutate(flat.id);
                            }
                          }}
                        >
                          {removeFlat.isPending ? "Deleting…" : "Delete"}
                        </button>
                      </div>
                    </div>
                  )}

                  {flatBoxes.length > 0 && (
                    <ArchitecturalFloorPlan
                      title="Floor Plan Layout"
                      compact
                      rooms={flatBoxes.map((b) => ({
                        key: b.id,
                        name: b.name,
                        sft: b.sft,
                        fundedSft: 0,
                      }))}
                    />
                  )}
                </li>
              );
            })}
        </ul>
        {(q.data ?? []).length > 0 && (
          (q.data ?? []).filter((flat) => {
            if (flatFilter === "AVAILABLE" && flat.status !== "AVAILABLE") return false;
            if (flatFilter === "RESERVED" && flat.status !== "RESERVED") return false;
            const t = flatSearch.trim().toLowerCase();
            if (!t) return true;
            return `${flat.name} ${flat.projectName ?? ""} ${flat.location} ${flat.flatType} ${flat.status} ${flat.reservedWedding?.brideName ?? ""} ${flat.reservedWedding?.groomName ?? ""}`
              .toLowerCase()
              .includes(t);
          }).length === 0 && (
            <p className="text-xs text-muted py-4 text-center">
              No flats match your filter ({flatFilter.toLowerCase()}) or search query.
            </p>
          )
        )}
      </div>

      {showMap && (
        <OsmLocationPicker
          initial={{ name: location, address: location, lat: locationLat, lng: locationLng }}
          onConfirm={(loc) => {
            setLocation(loc.address || loc.name);
            setLocationLat(loc.lat);
            setLocationLng(loc.lng);
            setLocationMapsUrl(loc.osmUrl);
            setShowMap(false);
          }}
          onClose={() => setShowMap(false)}
        />
      )}
    </div>
  );
}

function Gifts() {
  const q = useQuery({ queryKey: ["admin-gifts"], queryFn: () => endpoints.adminGifts() });
  return (
    <ul className="space-y-2 text-sm">
      {q.data?.map((gift) => (
        <li key={gift.id} className="card p-3">
          {gift.donorName} • {gift.unitKind} • {formatInr(gift.amountPaise)} • {gift.status} • {gift.wedding?.brideName} & {gift.wedding?.groomName}
        </li>
      ))}
    </ul>
  );
}

function Users() {
  const qc = useQueryClient();
  const [qtext, setQtext] = useState("");
  const [roleFilter, setRoleFilter] = useState<"ALL" | "ADMIN" | "HOST" | "GUEST" | "USER">("ALL");
  const q = useQuery({ queryKey: ["admin-users", qtext], queryFn: () => endpoints.adminUsers(qtext || undefined) });

  const block = useMutation({
    mutationFn: ({ id, reason }: { id: string; reason: string }) => endpoints.blockUser(id, reason),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["admin-users"] }),
  });

  const unblock = useMutation({
    mutationFn: (id: string) => endpoints.unblockUser(id),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["admin-users"] }),
  });

  const updateRole = useMutation({
    mutationFn: ({ id, role }: { id: string; role: string }) => endpoints.updateUserRole(id, role),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["admin-users"] }),
  });

  const allUsers = q.data ?? [];
  const adminCount = allUsers.filter((u) => (u.role || (u.isPlatformAdmin ? "ADMIN" : "USER")) === "ADMIN").length;
  const hostCount = allUsers.filter((u) => u.role === "HOST" || (u.role as string) === "COUPLE").length;
  const guestCount = allUsers.filter((u) => u.role === "GUEST").length;
  const userCount = allUsers.filter((u) => (u.role || (u.isPlatformAdmin ? "ADMIN" : "USER")) === "USER").length;

  const filteredUsers = allUsers.filter((user) => {
    let userRole = user.role || (user.isPlatformAdmin ? "ADMIN" : "USER");
    if ((userRole as string) === "COUPLE") userRole = "HOST";
    if (roleFilter !== "ALL" && userRole !== roleFilter) return false;
    return true;
  });

  return (
    <div className="space-y-4">
      {/* Header with Search and Role Filter Tabs */}
      <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <div className="flex flex-wrap gap-1.5">
          <button
            type="button"
            className={`chip ${roleFilter === "ALL" ? "chip-active" : ""}`}
            onClick={() => setRoleFilter("ALL")}
          >
            All Users ({allUsers.length})
          </button>
          <button
            type="button"
            className={`chip ${roleFilter === "ADMIN" ? "chip-active" : ""}`}
            onClick={() => setRoleFilter("ADMIN")}
          >
            Admins ({adminCount})
          </button>
          <button
            type="button"
            className={`chip ${roleFilter === "HOST" ? "chip-active" : ""}`}
            onClick={() => setRoleFilter("HOST")}
          >
            Hosts ({hostCount})
          </button>
          <button
            type="button"
            className={`chip ${roleFilter === "GUEST" ? "chip-active" : ""}`}
            onClick={() => setRoleFilter("GUEST")}
          >
            Guests ({guestCount})
          </button>
          <button
            type="button"
            className={`chip ${roleFilter === "USER" ? "chip-active" : ""}`}
            onClick={() => setRoleFilter("USER")}
          >
            Users ({userCount})
          </button>
        </div>

        <div className="relative w-full max-w-xs">
          <Search className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-maroon/50" />
          <input
            className="input pl-9"
            placeholder="Search name, phone, or occupation…"
            value={qtext}
            onChange={(e) => setQtext(e.target.value)}
          />
        </div>
      </div>

      {/* Users Table */}
      <div className="overflow-hidden rounded-2xl border border-maroon/20 bg-cream/30 shadow-sm">
        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-maroon/15 bg-gold/20 text-xs font-semibold uppercase tracking-wider text-maroon">
                <th className="py-3.5 pl-4 pr-3">User</th>
                <th className="px-3 py-3.5">Mobile</th>
                <th className="px-3 py-3.5">Occupation</th>
                <th className="px-3 py-3.5">Role</th>
                <th className="px-3 py-3.5">Status</th>
                <th className="py-3.5 pr-4 pl-3 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-maroon/10">
              {q.isLoading && (
                <tr>
                  <td colSpan={6} className="py-8 text-center text-sm text-muted">
                    Loading users…
                  </td>
                </tr>
              )}
              {!q.isLoading && filteredUsers.length === 0 && (
                <tr>
                  <td colSpan={6} className="py-8 text-center text-sm text-muted">
                    {qtext || roleFilter !== "ALL"
                      ? "No users match your search or filter."
                      : "No users registered yet."}
                  </td>
                </tr>
              )}
              {filteredUsers.map((user) => {
                let currentRole = user.role || (user.isPlatformAdmin ? "ADMIN" : "USER");
                if ((currentRole as string) === "COUPLE") currentRole = "HOST";
                const isBlocked = Boolean(user.blockedAt);

                return (
                  <tr key={user.id} className="transition-colors hover:bg-gold/10">
                    {/* User Profile */}
                    <td className="py-3.5 pl-4 pr-3">
                      <div className="flex items-center gap-3">
                        <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-maroon/10 font-display font-semibold text-maroon">
                          {(user.name?.[0] || user.phone?.slice(-2) || "U").toUpperCase()}
                        </div>
                        <div className="min-w-0">
                          <p className="truncate font-semibold text-maroon">
                            {user.name ?? "Unnamed"}
                          </p>
                          <p className="text-xs text-muted">
                            Joined {new Date(user.createdAt).toLocaleDateString("en-IN", { day: "numeric", month: "short", year: "numeric" })}
                          </p>
                        </div>
                      </div>
                    </td>

                    {/* Phone */}
                    <td className="px-3 py-3.5 font-mono text-xs text-maroon/90 whitespace-nowrap">
                      {user.phone}
                    </td>

                    {/* Occupation */}
                    <td className="px-3 py-3.5 text-xs text-maroon/80">
                      {user.occupation ?? <span className="text-muted">—</span>}
                    </td>

                    {/* Role */}
                    <td className="px-3 py-3.5 whitespace-nowrap">
                      <div className="flex items-center gap-2">
                        {currentRole === "ADMIN" && (
                          <span className="inline-flex items-center gap-1 rounded-full border border-amber-300 bg-amber-100 px-2.5 py-0.5 text-xs font-semibold text-amber-900">
                            <Shield className="h-3 w-3 text-amber-700" />
                            ADMIN
                          </span>
                        )}
                        {currentRole === "HOST" && (
                          <span className="inline-flex items-center gap-1 rounded-full border border-rose-300 bg-rose-100 px-2.5 py-0.5 text-xs font-semibold text-rose-900">
                            <Heart className="h-3 w-3 text-rose-700" />
                            HOST
                          </span>
                        )}
                        {currentRole === "GUEST" && (
                          <span className="inline-flex items-center gap-1 rounded-full border border-sky-300 bg-sky-100 px-2.5 py-0.5 text-xs font-medium text-sky-800">
                            <UserIcon className="h-3 w-3 text-sky-600" />
                            GUEST
                          </span>
                        )}
                        {currentRole === "USER" && (
                          <span className="inline-flex items-center gap-1 rounded-full border border-stone-300 bg-stone-100 px-2.5 py-0.5 text-xs font-medium text-stone-700">
                            <UserIcon className="h-3 w-3 text-stone-500" />
                            USER
                          </span>
                        )}

                        <select
                          className="cursor-pointer rounded-lg border border-maroon/20 bg-cream/50 px-2 py-0.5 text-xs font-medium text-maroon transition-colors hover:border-maroon/40 focus:outline-none focus:ring-1 focus:ring-maroon"
                          value={currentRole}
                          disabled={updateRole.isPending}
                          onChange={(e) => {
                            const newRole = e.target.value;
                            if (newRole !== currentRole) {
                              if (window.confirm(`Change role for ${user.name || user.phone} to ${newRole}?`)) {
                                updateRole.mutate({ id: user.id, role: newRole });
                              }
                            }
                          }}
                          title="Change user role"
                        >
                          <option value="USER">USER</option>
                          <option value="GUEST">GUEST</option>
                          <option value="HOST">HOST</option>
                          <option value="ADMIN">ADMIN</option>
                        </select>
                      </div>
                    </td>

                    {/* Status */}
                    <td className="px-3 py-3.5 whitespace-nowrap">
                      {isBlocked ? (
                        <div>
                          <span className="inline-flex items-center rounded-full border border-red-300 bg-red-100 px-2 py-0.5 text-xs font-medium text-red-800">
                            Blocked
                          </span>
                          {user.blockedReason && (
                            <p className="mt-0.5 max-w-[140px] truncate text-[11px] text-muted" title={user.blockedReason}>
                              {user.blockedReason}
                            </p>
                          )}
                        </div>
                      ) : (
                        <span className="inline-flex items-center rounded-full border border-emerald-300 bg-emerald-100 px-2 py-0.5 text-xs font-medium text-emerald-800">
                          Active
                        </span>
                      )}
                    </td>

                    {/* Actions */}
                    <td className="py-3.5 pr-4 pl-3 text-right whitespace-nowrap">
                      {isBlocked ? (
                        <button
                          type="button"
                          className="btn-ghost !py-1 !px-2.5 text-xs text-emerald-700 hover:bg-emerald-50 hover:border-emerald-300"
                          disabled={unblock.isPending}
                          onClick={() => unblock.mutate(user.id)}
                        >
                          {unblock.isPending ? "Unblocking…" : "Unblock"}
                        </button>
                      ) : (
                        <button
                          type="button"
                          className="btn-ghost !py-1 !px-2.5 text-xs text-red-700 hover:bg-red-50 hover:border-red-300"
                          disabled={block.isPending}
                          onClick={() => {
                            const reason = window.prompt(`Reason for blocking ${user.name || user.phone}?`);
                            if (reason?.trim()) {
                              block.mutate({ id: user.id, reason: reason.trim() });
                            }
                          }}
                        >
                          {block.isPending ? "Blocking…" : "Block"}
                        </button>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

function Content() {
  const q = useQuery({ queryKey: ["admin-content"], queryFn: endpoints.adminContent });
  const [en, setEn] = useState("");
  const save = useMutation({
    mutationFn: () => endpoints.saveContent({ disclaimer: { ...(q.data?.disclaimer ?? { en: "", hi: "", te: "" }), en: en || q.data?.disclaimer.en || "" } }),
  });
  return (
    <form className="card space-y-3 p-4" onSubmit={(e) => { e.preventDefault(); save.mutate(); }}>
      <Field label="English disclaimer">
        <textarea className="input min-h-40" defaultValue={q.data?.disclaimer.en} onChange={(e) => setEn(e.target.value)} />
      </Field>
      <p className="text-xs text-muted">Hindi and Telugu copies stay as stored unless you edit them here later. Support: {q.data?.supportPhone ?? "not set"}.</p>
      <button className="btn-primary">Save disclaimer</button>
    </form>
  );
}

function Analytics() {
  const q = useQuery({ queryKey: ["analytics"], queryFn: endpoints.analytics });
  const a = q.data;
  if (!a) return null;
  return (
    <div className="grid gap-3 sm:grid-cols-3">
      <Stat label="Revenue" value={formatInr(a.gifts.revenuePaise)} />
      <Stat label="RSVP → gift" value={`${Math.round(a.conversion.rsvpToGift * 100)}%`} />
      <Stat label="Link → RSVP" value={`${Math.round(a.conversion.linkToRsvp * 100)}%`} />
      <div className="card p-4 sm:col-span-3 text-sm">
        <p>Weddings: {JSON.stringify(a.weddings)}</p>
        <p className="mt-2">Flats: {JSON.stringify(a.flats)}</p>
        <ul className="mt-2">{a.topWeddings.map((w) => <li key={w.slug}>{w.couple} • {formatInr(w.amountPaise)}</li>)}</ul>
      </div>
    </div>
  );
}

function Complaints() {
  const qc = useQueryClient();
  const q = useQuery({ queryKey: ["complaints"], queryFn: endpoints.complaints });
  const update = useMutation({
    mutationFn: (id: string) => endpoints.updateComplaint(id, { status: "RESOLVED", resolution: "Reviewed" }),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["complaints"] }),
  });
  return (
    <ul className="space-y-2 text-sm">
      {q.data?.map((row) => (
        <li key={row.id} className="card p-3">
          <p className="font-semibold">{row.subject} • {row.status}</p>
          <p>{row.message}</p>
          <p className="text-xs text-muted">{row.user?.name} • {row.user?.phone}</p>
          {row.status !== "RESOLVED" && <button className="btn-ghost mt-2 !py-1" onClick={() => update.mutate(row.id)}>Mark resolved</button>}
        </li>
      ))}
    </ul>
  );
}

function Stat({ label, value }: { label: string; value: string }) {
  return (
    <div className="card p-4">
      <p className="text-xs text-muted">{label}</p>
      <p className="font-display text-2xl font-bold text-maroon">{value}</p>
    </div>
  );
}

export function PlatformDesk() {
  return (
    <RequireAuth>
      <Desk />
    </RequireAuth>
  );
}
