"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { MapPin, Plus, Search, Trash2 } from "lucide-react";
import { useState } from "react";
import { OsmLocationPicker } from "@/components/osm-location-picker";
import { RequireAuth } from "@/components/require-auth";
import { ArchitecturalFloorPlan } from "@/components/wedding/architectural-floor-plan";
import { errorMessage, Field } from "@/components/ui";
import { endpoints } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { formatInr } from "@/lib/format";

const TABS = ["Approvals", "Flats", "Gifts", "Users", "Content", "Analytics", "Complaints"] as const;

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
      <div className="mt-6">{tab === "Approvals" ? <Approvals /> : tab === "Flats" ? <Flats /> : tab === "Gifts" ? <Gifts /> : tab === "Users" ? <Users /> : tab === "Content" ? <Content /> : tab === "Analytics" ? <Analytics /> : <Complaints />}</div>
    </div>
  );
}

function Approvals() {
  const qc = useQueryClient();
  const q = useQuery({ queryKey: ["approvals"], queryFn: endpoints.approvals });
  const flatsQ = useQuery({ queryKey: ["admin-flats"], queryFn: endpoints.adminFlats });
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

  const term = search.trim().toLowerCase();
  const filtered = (q.data ?? []).filter((row) => {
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

  return (
    <div className="space-y-4">
      <div className="relative">
        <Search className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-maroon/50" />
        <input
          className="input pl-9"
          placeholder="Search pending registrations by couple name, city, phone, slug, or venue…"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
        />
      </div>
      {filtered.map((row) => {
        const assignedFlatId = selectedFlats[row.id] ?? row.flat?.id ?? availableFlats[0]?.id ?? "";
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

            <div className="rounded-xl border border-maroon/15 bg-white/60 p-3">
              <label className="label">Assign Flat for Registry</label>
              <select
                className="input mt-1"
                value={assignedFlatId}
                onChange={(e) => setSelectedFlats((prev) => ({ ...prev, [row.id]: e.target.value }))}
              >
                {row.flat && row.flat.status !== "AVAILABLE" && (
                  <option value={row.flat.id}>
                    {row.flat.name} ({row.flat.location}) — {row.flat.totalSft} sq.ft.
                  </option>
                )}
                {availableFlats.map((flat) => (
                  <option key={flat.id} value={flat.id}>
                    {flat.name} ({flat.location}) — {flat.totalSft} sq.ft. • {formatInr(flat.pricePerSftPaise)}/sq.ft.
                  </option>
                ))}
                {!availableFlats.length && !row.flat && (
                  <option value="">No available flats — register one in the Flats tab</option>
                )}
              </select>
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
            </div>
          </article>
        );
      })}
      {q.isSuccess && !filtered.length && (
        <p className="text-sm text-muted">
          {term ? "No matching registrations found." : "No registrations waiting for approval."}
        </p>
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
  const q = useQuery({ queryKey: ["admin-flats"], queryFn: endpoints.adminFlats });
  const [name, setName] = useState("");
  const [projectName, setProjectName] = useState("");
  const [location, setLocation] = useState("");
  const [locationLat, setLocationLat] = useState<number | undefined>(undefined);
  const [locationLng, setLocationLng] = useState<number | undefined>(undefined);
  const [locationMapsUrl, setLocationMapsUrl] = useState<string | undefined>(undefined);
  const [showMap, setShowMap] = useState(false);
  const [editingFlatId, setEditingFlatId] = useState<string | null>(null);
  const [flatType, setFlatType] = useState("2 BHK");
  const [flatSearch, setFlatSearch] = useState("");
  const [pricePerSft, setPricePerSft] = useState(4500);
  const [brickRatio, setBrickRatio] = useState(10);
  const [customTarget, setCustomTarget] = useState<number | null>(null);
  const [areas, setAreas] = useState<AreaDraft[]>([
    { id: "a1", name: "Living Room", sft: 350, icon: "weekend" },
    { id: "a2", name: "Master Bedroom", sft: 240, icon: "king_bed" },
    { id: "a3", name: "Kitchen & Dining", sft: 160, icon: "kitchen" },
    { id: "a4", name: "Bathroom 1", sft: 60, icon: "bathtub" },
    { id: "a5", name: "Balcony", sft: 80, icon: "balcony" },
    { id: "a6", name: "Parking Area", sft: 140, icon: "local_parking" },
  ]);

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
      const payload = {
        name: name.trim(),
        projectName: projectName.trim() || undefined,
        location: location.trim(),
        locationLat,
        locationLng,
        locationMapsUrl,
        flatType: flatType.trim(),
        pricePerSft,
        brickRatio,
        targetAmount: Math.max(1, targetAmount),
        areas: layoutBoxes.map((a) => ({
          name: a.name.trim(),
          sft: Math.max(1, Math.round(a.sft)),
          icon: a.icon,
          x: a.x,
          y: a.y,
          w: a.w,
          h: a.h,
        })),
      };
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
            <button type="button" onClick={resetForm} className="btn-ghost !py-1 text-xs">
              Cancel Edit
            </button>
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
          <h3 className="font-display text-base font-bold text-maroon">Registered Flats ({q.data?.length ?? 0})</h3>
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
              const t = flatSearch.trim().toLowerCase();
              if (!t) return true;
              return `${flat.name} ${flat.location} ${flat.flatType} ${flat.status}`.toLowerCase().includes(t);
            })
            .map((flat) => {
            const perBrick = flat.brickRatio > 0 ? flat.pricePerSftPaise / flat.brickRatio : 0;
            const isSelected = editingFlatId === flat.id;
            const flatBoxes = computeLayoutBoxes(
              flat.areas.map((a) => ({ id: a.id, name: a.name, sft: a.sft, icon: a.icon ?? "home" })),
            );
            return (
              <li
                key={flat.id}
                onClick={() => loadFlatForEdit(flat)}
                className={`card cursor-pointer space-y-2.5 p-4 text-sm transition hover:border-maroon ${
                  isSelected ? "border-2 border-maroon bg-gold/10" : ""
                }`}
              >
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <p className="font-semibold text-maroon">{flat.name}</p>
                    <p className="text-xs text-muted">{flat.flatType} • {flat.location}</p>
                  </div>
                  <div className="flex items-center gap-1.5">
                    <span className="rounded-full border border-maroon/25 bg-gold/25 px-2.5 py-0.5 text-[10px] font-bold uppercase text-maroon">
                      {flat.status}
                    </span>
                    <span className="text-[11px] font-semibold text-maroon underline">
                      {isSelected ? "Editing" : "Edit"}
                    </span>
                  </div>
                </div>
                <p className="text-xs font-medium text-maroon">
                  {flat.totalSft} sq.ft. • {formatInr(flat.pricePerSftPaise)} / sq.ft. • {flat.brickRatio} bricks = 1 sq.ft. ({formatInr(perBrick)}/brick)
                </p>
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
  const q = useQuery({ queryKey: ["admin-users", qtext], queryFn: () => endpoints.adminUsers(qtext || undefined) });
  const block = useMutation({
    mutationFn: (id: string) => endpoints.blockUser(id, prompt("Reason for blocking?") || "Abusive account"),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["admin-users"] }),
  });
  const unblock = useMutation({
    mutationFn: (id: string) => endpoints.unblockUser(id),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ["admin-users"] }),
  });
  return (
    <div>
      <input className="input mb-3 max-w-xs" placeholder="Search name or phone" value={qtext} onChange={(e) => setQtext(e.target.value)} />
      <ul className="space-y-2 text-sm">
        {q.data?.map((user) => (
          <li key={user.id} className="card flex items-center justify-between p-3">
            <span>{user.name ?? "Unnamed"} • {user.phone} • {user.occupation ?? "—"} {user.blockedAt ? "• blocked" : ""}</span>
            {user.blockedAt ? (
              <button className="btn-ghost !py-1" onClick={() => unblock.mutate(user.id)}>Unblock</button>
            ) : (
              <button className="btn-ghost !py-1" onClick={() => block.mutate(user.id)}>Block</button>
            )}
          </li>
        ))}
      </ul>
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
