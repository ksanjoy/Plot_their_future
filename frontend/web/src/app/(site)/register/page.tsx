"use client";

import { useMutation } from "@tanstack/react-query";
import Link from "next/link";
import { useRef, useState } from "react";
import {
  CheckCircle2,
  Clock,
  FileText,
  Film,
  ImagePlus,
  MapPin,
  Pencil,
  Plus,
  Sparkles,
  Trash2,
  Upload,
} from "lucide-react";
import { IndianCitySelect } from "@/components/indian-city-select";
import { OsmLocationPicker } from "@/components/osm-location-picker";
import { RequireAuth } from "@/components/require-auth";
import { errorMessage, Field } from "@/components/ui";
import { endpoints } from "@/lib/api";
import { INDIAN_CITIES } from "@/lib/indian-cities";

const DEFAULT_CEREMONIES = ["Engagement", "Haldi", "Mehendi", "Sangeet", "Wedding", "Reception"];

interface CeremonyDraft {
  id: string;
  title: string;
  startsAt: string;
  venueName: string;
  venueAddress: string;
  venueMapsUrl: string;
  venueLat?: number;
  venueLng?: number;
  images: string[];
}

const STEP_LABELS = ["Invitation & Couple", "Couple Media", "Ceremonies", "Review & Submit"];

function RegisterWizard() {
  const [step, setStep] = useState(0);
  const [error, setError] = useState<string | null>(null);
  const [submitted, setSubmitted] = useState<{ slug: string; approvalStatus: string } | null>(null);

  // File input refs
  const cardInputRef = useRef<HTMLInputElement>(null);
  const coverInputRef = useRef<HTMLInputElement>(null);
  const videoInputRef = useRef<HTMLInputElement>(null);

  // Step 1: Invitation & Couple
  const [cardImageUrl, setCardImageUrl] = useState<string | null>(null);
  const [cardFileName, setCardFileName] = useState<string | null>(null);
  const [cardIsPdf, setCardIsPdf] = useState(false);
  const [cardProgress, setCardProgress] = useState<number | null>(null);
  const [extracting, setExtracting] = useState(false);
  const [extractedBanner, setExtractedBanner] = useState(false);
  const [cardError, setCardError] = useState<string | null>(null);
  const [isCardDragging, setIsCardDragging] = useState(false);

  const [brideName, setBrideName] = useState("");
  const [groomName, setGroomName] = useState("");
  const [city, setCity] = useState("");
  const [contactMobile, setContactMobile] = useState("");
  const [welcomeNote, setWelcomeNote] = useState("");

  // Step 2: Optional Media
  const [coverPhotoUrl, setCoverPhotoUrl] = useState<string | null>(null);
  const [coverProgress, setCoverProgress] = useState<number | null>(null);
  const [coverError, setCoverError] = useState<string | null>(null);
  const [videoInviteUrl, setVideoInviteUrl] = useState<string | null>(null);
  const [videoFileName, setVideoFileName] = useState<string | null>(null);
  const [videoProgress, setVideoProgress] = useState<number | null>(null);
  const [videoError, setVideoError] = useState<string | null>(null);

  // Step 3: Ceremonies
  const [ceremonies, setCeremonies] = useState<CeremonyDraft[]>([]);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [cTitle, setCTitle] = useState("");
  const [cStartsAt, setCStartsAt] = useState("");
  const [cVenueName, setCVenueName] = useState("");
  const [cVenueAddress, setCVenueAddress] = useState("");
  const [cVenueMapsUrl, setCVenueMapsUrl] = useState("");
  const [cLat, setCLat] = useState<number | undefined>(undefined);
  const [cLng, setCLng] = useState<number | undefined>(undefined);
  const [cImages, setCImages] = useState<string[]>([]);
  const [cImgUploading, setCImgUploading] = useState(false);
  const [showEditor, setShowEditor] = useState(false);
  const [showMapPicker, setShowMapPicker] = useState(false);

  const submitMutation = useMutation({
    mutationFn: () =>
      endpoints.registerWedding({
        brideName: brideName.trim(),
        groomName: groomName.trim(),
        welcomeNote: welcomeNote.trim() || undefined,
        city: city.trim() || undefined,
        contactMobile: contactMobile.trim(),
        cardImageUrl: cardImageUrl || undefined,
        coverPhotoUrl: coverPhotoUrl || undefined,
        videoInviteUrl: videoInviteUrl || undefined,
        ceremonies: ceremonies.map((c) => ({
          title: c.title.trim(),
          startsAt: new Date(c.startsAt).toISOString(),
          venueName: c.venueName.trim(),
          venueAddress: c.venueAddress.trim() || undefined,
          venueMapsUrl: c.venueMapsUrl.trim() || undefined,
          venueLat: c.venueLat,
          venueLng: c.venueLng,
          images: c.images,
        })),
      }),
    onSuccess: (res) => {
      setSubmitted({ slug: res.slug, approvalStatus: res.approvalStatus });
    },
    onError: (err) => setError(errorMessage(err)),
  });

  async function handleInvitationFile(file: File | undefined) {
    if (!file) return;
    setCardError(null);
    setError(null);

    const ext = file.name.split(".").pop()?.toLowerCase() ?? "";
    const validExts = ["jpg", "jpeg", "png", "webp", "pdf"];
    const validMimes = [
      "image/jpeg",
      "image/jpg",
      "image/pjpeg",
      "image/jfif",
      "image/png",
      "image/x-png",
      "image/webp",
      "application/pdf",
      "application/x-pdf",
      "application/acrobat",
      "text/pdf",
      "application/octet-stream",
      "",
    ];

    if (!validExts.includes(ext) && !validMimes.includes(file.type.toLowerCase())) {
      setCardError("Please upload a JPG, PNG, WEBP, or PDF invitation card.");
      return;
    }
    if (file.size > 15 * 1024 * 1024) {
      setCardError("Invitation file must be under 15 MB.");
      return;
    }

    setCardProgress(10);
    setCardFileName(file.name);
    const isPdf = ext === "pdf" || file.type === "application/pdf";
    setCardIsPdf(isPdf);

    try {
      const up = await endpoints.uploadRegistrationMedia("card", file, (pct) => setCardProgress(pct));
      setCardImageUrl(up.url);
      setCardProgress(null);

      // Extract invitation details in background (non-blocking for upload success)
      setExtracting(true);
      try {
        const exRes = await endpoints.extractInvitation(file);
        const ex = exRes.extracted;
        if (!brideName.trim() && ex.brideName) setBrideName(ex.brideName);
        if (!groomName.trim() && ex.groomName) setGroomName(ex.groomName);
        if (!city && ex.city) {
          const match = INDIAN_CITIES.find((c) => c.toLowerCase().startsWith(ex.city!.toLowerCase()));
          setCity(match ?? ex.city);
        }
        if (!welcomeNote.trim() && ex.welcomeNote) setWelcomeNote(ex.welcomeNote);
        setExtractedBanner(true);
      } catch (exErr) {
        console.warn("Could not auto-extract fields from invitation:", exErr);
      } finally {
        setExtracting(false);
      }
    } catch (err) {
      console.error("Upload invitation failed:", err);
      setCardError(errorMessage(err) || "Failed to upload invitation. Please try again.");
      setCardProgress(null);
    }
  }

  async function handleCoverFile(file: File | undefined) {
    if (!file) return;
    setCoverError(null);
    setError(null);
    const ext = file.name.split(".").pop()?.toLowerCase() ?? "";
    const validExts = ["jpg", "jpeg", "png", "webp"];
    if (!validExts.includes(ext) && !["image/jpeg", "image/png", "image/webp", "image/jpg"].includes(file.type.toLowerCase())) {
      setCoverError("Cover photo must be JPG, PNG, or WEBP.");
      return;
    }
    setCoverProgress(10);
    try {
      const up = await endpoints.uploadRegistrationMedia("cover", file, (pct) => setCoverProgress(pct));
      setCoverPhotoUrl(up.url);
    } catch (err) {
      setCoverError(errorMessage(err) || "Cover photo upload failed.");
    } finally {
      setCoverProgress(null);
    }
  }

  async function handleVideoFile(file: File | undefined) {
    if (!file) return;
    setVideoError(null);
    setError(null);
    const ext = file.name.split(".").pop()?.toLowerCase() ?? "";
    const validExts = ["mp4", "webm", "mov"];
    if (!validExts.includes(ext) && !["video/mp4", "video/webm", "video/quicktime"].includes(file.type.toLowerCase())) {
      setVideoError("Video must be MP4, WEBM, or MOV.");
      return;
    }
    if (file.size > 50 * 1024 * 1024) {
      setVideoError("Wedding video must be under 50 MB.");
      return;
    }
    setVideoProgress(10);
    setVideoFileName(file.name);
    try {
      const up = await endpoints.uploadRegistrationMedia("video", file, (pct) => setVideoProgress(pct));
      setVideoInviteUrl(up.url);
    } catch (err) {
      setVideoError(errorMessage(err) || "Video upload failed.");
    } finally {
      setVideoProgress(null);
    }
  }

  function openNewCeremony(presetTitle = "") {
    setEditingId(null);
    setCTitle(presetTitle);
    setCStartsAt("");
    setCVenueName("");
    setCVenueAddress("");
    setCVenueMapsUrl("");
    setCLat(undefined);
    setCLng(undefined);
    setCImages([]);
    setShowEditor(true);
    setError(null);
  }

  function openEditCeremony(c: CeremonyDraft) {
    setEditingId(c.id);
    setCTitle(c.title);
    setCStartsAt(c.startsAt);
    setCVenueName(c.venueName);
    setCVenueAddress(c.venueAddress);
    setCVenueMapsUrl(c.venueMapsUrl);
    setCLat(c.venueLat);
    setCLng(c.venueLng);
    setCImages(c.images);
    setShowEditor(true);
    setError(null);
  }

  function saveCeremonyDraft() {
    if (!cTitle.trim() || !cStartsAt || !cVenueName.trim()) {
      setError("Ceremony name, date/time, and venue name are required.");
      return;
    }
    setError(null);
    const next: CeremonyDraft = {
      id: editingId ?? `${Date.now()}-${Math.random().toString(36).slice(2, 6)}`,
      title: cTitle.trim(),
      startsAt: cStartsAt,
      venueName: cVenueName.trim(),
      venueAddress: cVenueAddress.trim(),
      venueMapsUrl: cVenueMapsUrl.trim(),
      venueLat: cLat,
      venueLng: cLng,
      images: cImages,
    };
    setCeremonies((prev) => (editingId ? prev.map((x) => (x.id === editingId ? next : x)) : [...prev, next]));
    setShowEditor(false);
  }

  function handleNext() {
    setError(null);
    if (step === 0) {
      if (!brideName.trim() || !groomName.trim()) {
        setError("Please enter both bride and groom names.");
        return;
      }
      if (!city.trim()) {
        setError("Please select your city.");
        return;
      }
      if (contactMobile.trim().length < 6) {
        setError("Please enter a valid contact mobile number.");
        return;
      }
    }
    if (step === 2 && ceremonies.length === 0) {
      setError("Please add at least one wedding ceremony.");
      return;
    }
    setStep((s) => Math.min(3, s + 1));
  }

  if (submitted) {
    return (
      <div className="mx-auto max-w-xl px-4 py-14">
        <div className="card p-8 text-center">
          <Clock className="mx-auto h-12 w-12 text-maroon" />
          <h1 className="mt-4 font-display text-2xl font-bold text-maroon">Submitted for Admin Approval</h1>
          <span className="mt-3 inline-flex items-center gap-1.5 rounded-full border border-maroon/30 bg-gold/30 px-3 py-1 text-xs font-bold text-maroon">
            <CheckCircle2 className="h-3.5 w-3.5" /> Status: {submitted.approvalStatus}
          </span>
          <p className="mt-4 text-sm text-maroon/80">
            Your marriage registration (<span className="font-semibold">{submitted.slug}</span>) is now in the admin review queue. We will notify you on{" "}
            <span className="font-semibold">{contactMobile}</span> once approved.
          </p>
          <div className="mt-6 flex justify-center gap-3">
            <Link href="/admin" className="btn-primary">
              View My Weddings
            </Link>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="mx-auto w-full max-w-3xl px-4 py-10">
      <p className="text-xs font-semibold tracking-[0.25em] text-maroon uppercase">Marriage Registration</p>
      <h1 className="mt-1 font-display text-3xl font-bold text-maroon">Register a marriage</h1>
      <p className="mt-1 text-sm text-maroon/75">Complete the steps below to submit your celebration for admin approval.</p>

      {/* Progress Stepper */}
      <div className="mt-6 grid grid-cols-4 gap-2">
        {STEP_LABELS.map((label, idx) => (
          <div key={label}>
            <div className={`h-1.5 rounded-full transition ${idx <= step ? "bg-maroon" : "bg-maroon/20"}`} />
            <p className={`mt-1.5 text-[11px] font-semibold ${idx === step ? "text-maroon" : "text-maroon/55"}`}>
              {idx + 1}. {label}
            </p>
          </div>
        ))}
      </div>

      {/* Step 1: Invitation & Couple */}
      {step === 0 && (
        <div className="mt-6 space-y-5">
          <div className="card p-6">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div>
                <h2 className="font-display text-lg font-bold text-maroon">Wedding Invitation Card</h2>
                <p className="mt-0.5 text-xs text-maroon/70">Upload JPG, PNG, WEBP, or PDF. We will extract details for you to review.</p>
              </div>
              <span className="rounded-full bg-gold/20 px-2.5 py-0.5 text-[11px] font-semibold text-maroon">
                Optional
              </span>
            </div>

            <div
              className={`mt-4 rounded-2xl border-2 border-dashed p-6 text-center transition ${
                isCardDragging ? "border-maroon bg-gold/15" : "border-maroon/20 hover:border-maroon/40"
              }`}
              onDragOver={(e) => {
                e.preventDefault();
                setIsCardDragging(true);
              }}
              onDragLeave={() => setIsCardDragging(false)}
              onDrop={(e) => {
                e.preventDefault();
                setIsCardDragging(false);
                void handleInvitationFile(e.dataTransfer.files?.[0]);
              }}
            >
              {cardImageUrl && !cardIsPdf && (
                <div className="mb-4">
                  <img
                    src={cardImageUrl}
                    alt="Invitation preview"
                    className="mx-auto max-h-60 rounded-xl object-contain border border-maroon/15 shadow-sm"
                  />
                  <p className="mt-2 text-xs font-semibold text-emerald-800 flex items-center justify-center gap-1">
                    <CheckCircle2 size={14} /> Invitation Attached ({cardFileName ?? "Image"})
                  </p>
                </div>
              )}

              {cardFileName && cardIsPdf && (
                <div className="mb-4 inline-flex items-center gap-3 rounded-xl border border-emerald-300 bg-emerald-50 px-4 py-3 text-sm text-emerald-900 shadow-sm">
                  <FileText className="h-6 w-6 text-emerald-700" />
                  <div className="text-left">
                    <p className="font-semibold">{cardFileName}</p>
                    <p className="text-[11px] text-emerald-700">PDF Invitation Attached</p>
                  </div>
                </div>
              )}

              {cardProgress !== null && (
                <div className="mx-auto mb-3 max-w-xs space-y-1">
                  <div className="h-2 w-full overflow-hidden rounded-full bg-maroon/15">
                    <div className="h-full bg-maroon transition-all" style={{ width: `${cardProgress}%` }} />
                  </div>
                  <p className="text-[11px] text-maroon/80 font-medium">Uploading… {cardProgress}%</p>
                </div>
              )}

              {extracting && (
                <div className="mb-3 inline-flex items-center gap-2 rounded-lg bg-gold/30 px-3 py-1.5 text-xs font-medium text-maroon">
                  <Sparkles className="h-4 w-4 animate-spin text-maroon" />
                  Reading invitation details…
                </div>
              )}

              {extractedBanner && (
                <div className="mx-auto mb-3 max-w-md flex items-center justify-center gap-2 rounded-xl bg-gold/25 px-3 py-2 text-xs font-medium text-maroon">
                  <Sparkles className="h-4 w-4 shrink-0" />
                  Invitation details auto-filled. Please review and edit the fields below.
                </div>
              )}

              {cardError && (
                <div className="mx-auto mb-3 max-w-md rounded-xl border border-red-300 bg-red-50 p-3 text-xs text-red-700 text-left">
                  <p className="font-semibold">Upload issue</p>
                  <p className="mt-0.5">{cardError}</p>
                </div>
              )}

              <input
                ref={cardInputRef}
                type="file"
                accept=".jpg,.jpeg,.png,.webp,.pdf,image/jpeg,image/png,image/webp,application/pdf"
                className="hidden"
                onChange={(e) => {
                  const f = e.target.files?.[0];
                  e.target.value = "";
                  void handleInvitationFile(f);
                }}
              />

              <div className="flex flex-wrap items-center justify-center gap-2">
                <button
                  type="button"
                  onClick={() => cardInputRef.current?.click()}
                  disabled={cardProgress !== null || extracting}
                  className="btn-primary flex items-center gap-2 !py-2 text-xs"
                >
                  <Upload className="h-4 w-4" />
                  {cardImageUrl ? "Replace Invitation" : "Upload Invitation (JPG, PNG, PDF)"}
                </button>
                {cardImageUrl && (
                  <button
                    type="button"
                    onClick={() => {
                      setCardImageUrl(null);
                      setCardFileName(null);
                      setCardIsPdf(false);
                      setExtractedBanner(false);
                    }}
                    className="btn-ghost !py-2 text-xs text-maroon"
                  >
                    Remove
                  </button>
                )}
              </div>
              <p className="mt-2 text-[11px] text-muted">
                Or drag &amp; drop your invitation file here (up to 15 MB)
              </p>
            </div>
          </div>

          <div className="card space-y-4 p-6">
            <h2 className="font-display text-lg font-bold text-maroon">Couple Details</h2>
            <div className="grid gap-3 sm:grid-cols-2">
              <Field label="Bride Name *">
                <input className="input" value={brideName} onChange={(e) => setBrideName(e.target.value)} placeholder="e.g. Ananya" required />
              </Field>
              <Field label="Groom Name *">
                <input className="input" value={groomName} onChange={(e) => setGroomName(e.target.value)} placeholder="e.g. Rahul" required />
              </Field>
            </div>
            <div className="grid gap-3 sm:grid-cols-2">
              <Field label="City (India) *">
                <IndianCitySelect value={city} onChange={setCity} />
              </Field>
              <Field label="Contact Mobile for Admin *">
                <input className="input" value={contactMobile} onChange={(e) => setContactMobile(e.target.value)} placeholder="+91 98765 43210" required />
              </Field>
            </div>
            <Field label="Your Story / Welcome Note">
              <textarea className="input min-h-24" value={welcomeNote} onChange={(e) => setWelcomeNote(e.target.value)} placeholder="Share a short welcome note for your guests…" />
            </Field>
          </div>
        </div>
      )}

      {/* Step 2: Optional Media */}
      {step === 1 && (
        <div className="card mt-6 space-y-6 p-6">
          <div>
            <h2 className="font-display text-lg font-bold text-maroon">Couple Media (Optional)</h2>
            <p className="mt-0.5 text-xs text-maroon/70">Add a couple cover photo and/or wedding invite video. You can skip this step.</p>
          </div>

          <div>
            <p className="label">Couple Cover Photo</p>
            {coverPhotoUrl && (
              <div className="relative mb-3">
                <img src={coverPhotoUrl} alt="Couple cover" className="max-h-60 w-full rounded-xl object-cover border border-maroon/15" />
                <button
                  type="button"
                  onClick={() => setCoverPhotoUrl(null)}
                  className="absolute top-2 right-2 rounded-full bg-maroon px-2.5 py-1 text-xs font-semibold text-ivory"
                >
                  Remove
                </button>
              </div>
            )}
            {coverProgress !== null && (
              <div className="mb-2 h-2 w-full overflow-hidden rounded-full bg-maroon/15">
                <div className="h-full bg-maroon transition-all" style={{ width: `${coverProgress}%` }} />
              </div>
            )}
            {coverError && (
              <div className="mb-2 rounded-xl border border-red-300 bg-red-50 p-2.5 text-xs text-red-700">
                {coverError}
              </div>
            )}
            <input
              ref={coverInputRef}
              type="file"
              accept=".jpg,.jpeg,.png,.webp,image/jpeg,image/png,image/webp"
              className="hidden"
              onChange={(e) => {
                const f = e.target.files?.[0];
                e.target.value = "";
                void handleCoverFile(f);
              }}
            />
            <button
              type="button"
              onClick={() => coverInputRef.current?.click()}
              disabled={coverProgress !== null}
              className="btn-ghost"
            >
              <ImagePlus className="h-4 w-4" />
              {coverPhotoUrl ? "Change Cover Photo" : "Upload Cover Photo"}
            </button>
          </div>

          <div>
            <p className="label">Wedding Video (Optional)</p>
            {videoInviteUrl && (
              <div className="mb-3 flex items-center justify-between rounded-xl border border-maroon/20 bg-white/70 p-3 text-sm">
                <div className="flex items-center gap-2">
                  <Film className="h-5 w-5 text-maroon" />
                  <span className="font-semibold text-maroon">{videoFileName ?? "Wedding video uploaded"}</span>
                </div>
                <button type="button" onClick={() => { setVideoInviteUrl(null); setVideoFileName(null); }} className="text-xs font-semibold text-maroon underline">
                  Remove
                </button>
              </div>
            )}
            {videoProgress !== null && (
              <div className="mb-2 h-2 w-full overflow-hidden rounded-full bg-maroon/15">
                <div className="h-full bg-maroon transition-all" style={{ width: `${videoProgress}%` }} />
              </div>
            )}
            {videoError && (
              <div className="mb-2 rounded-xl border border-red-300 bg-red-50 p-2.5 text-xs text-red-700">
                {videoError}
              </div>
            )}
            <input
              ref={videoInputRef}
              type="file"
              accept=".mp4,.webm,.mov,video/mp4,video/webm,video/quicktime"
              className="hidden"
              onChange={(e) => {
                const f = e.target.files?.[0];
                e.target.value = "";
                void handleVideoFile(f);
              }}
            />
            <button
              type="button"
              onClick={() => videoInputRef.current?.click()}
              disabled={videoProgress !== null}
              className="btn-ghost"
            >
              <Film className="h-4 w-4" />
              {videoInviteUrl ? "Replace Video" : "Upload Wedding Video (MP4/WEBM/MOV)"}
            </button>
          </div>
        </div>
      )}

      {/* Step 3: Ceremonies & Locations */}
      {step === 2 && (
        <div className="card mt-6 space-y-5 p-6">
          <div>
            <h2 className="font-display text-lg font-bold text-maroon">Wedding Ceremonies</h2>
            <p className="mt-0.5 text-xs text-maroon/70">Pick a suggestion or add a custom ceremony with its OpenStreetMap location.</p>
          </div>

          <div className="flex flex-wrap gap-2">
            {DEFAULT_CEREMONIES.map((name) => (
              <button key={name} type="button" onClick={() => openNewCeremony(name)} className="chip hover:bg-gold/30">
                <Plus className="h-3.5 w-3.5" /> {name}
              </button>
            ))}
            <button type="button" onClick={() => openNewCeremony("")} className="chip chip-active">
              <Plus className="h-3.5 w-3.5" /> Custom Ceremony
            </button>
          </div>

          {showEditor && (
            <div className="space-y-3 rounded-2xl border border-maroon/25 bg-white/70 p-4">
              <p className="font-display text-sm font-bold text-maroon">{editingId ? "Edit Ceremony" : "New Ceremony"}</p>
              <div className="grid gap-3 sm:grid-cols-2">
                <Field label="Ceremony Name *">
                  <input className="input" value={cTitle} onChange={(e) => setCTitle(e.target.value)} placeholder="e.g. Haldi" />
                </Field>
                <Field label="Date and Time *">
                  <input className="input" type="datetime-local" value={cStartsAt} onChange={(e) => setCStartsAt(e.target.value)} />
                </Field>
              </div>
              <div>
                <button type="button" onClick={() => setShowMapPicker(true)} className="btn-ghost text-xs">
                  <MapPin className="h-4 w-4" />
                  {cLat !== undefined ? "Update Location on OpenStreetMap" : "Pick Location on OpenStreetMap"}
                </button>
                {cLat !== undefined && cLng !== undefined && (
                  <span className="ml-3 text-xs text-maroon/70">
                    Pinned: {cLat.toFixed(5)}, {cLng.toFixed(5)}
                  </span>
                )}
              </div>
              <div className="grid gap-3 sm:grid-cols-2">
                <Field label="Venue Name *">
                  <input className="input" value={cVenueName} onChange={(e) => setCVenueName(e.target.value)} placeholder="e.g. Taj Falaknuma Palace" />
                </Field>
                <Field label="Venue Address">
                  <input className="input" value={cVenueAddress} onChange={(e) => setCVenueAddress(e.target.value)} placeholder="Full address" />
                </Field>
              </div>
              <div>
                <p className="label">Ceremony Images (Optional)</p>
                <div className="flex flex-wrap items-center gap-2">
                  {cImages.map((img, i) => (
                    <div key={img} className="relative h-14 w-14 overflow-hidden rounded-lg border border-maroon/20">
                      <img src={img} alt="Ceremony" className="h-full w-full object-cover" />
                      <button
                        type="button"
                        onClick={() => setCImages((prev) => prev.filter((_, idx) => idx !== i))}
                        className="absolute top-0.5 right-0.5 rounded-full bg-maroon px-1 text-[10px] text-ivory"
                      >
                        ×
                      </button>
                    </div>
                  ))}
                  {cImages.length < 6 && (
                    <label className="btn-ghost cursor-pointer py-1.5 text-xs">
                      {cImgUploading ? "Uploading…" : "+ Add Photo"}
                      <input
                        type="file"
                        accept=".jpg,.jpeg,.png,.webp"
                        className="hidden"
                        onChange={async (e) => {
                          const file = e.target.files?.[0];
                          if (!file) return;
                          setCImgUploading(true);
                          try {
                            const up = await endpoints.uploadRegistrationMedia("ceremony", file);
                            setCImages((prev) => [...prev, up.url]);
                          } catch (err) {
                            setError(errorMessage(err));
                          } finally {
                            setCImgUploading(false);
                          }
                        }}
                      />
                    </label>
                  )}
                </div>
              </div>
              <div className="flex justify-end gap-2 pt-2">
                <button type="button" onClick={() => setShowEditor(false)} className="btn-ghost text-xs">
                  Cancel
                </button>
                <button type="button" onClick={saveCeremonyDraft} className="btn-primary text-xs">
                  {editingId ? "Save Changes" : "Add Ceremony"}
                </button>
              </div>
            </div>
          )}

          {ceremonies.length === 0 ? (
            <p className="rounded-xl border border-dashed border-maroon/25 p-5 text-center text-xs text-maroon/65">
              No ceremonies added yet. Click any suggestion above to add one.
            </p>
          ) : (
            <div className="space-y-3">
              {ceremonies.map((c) => (
                <div key={c.id} className="flex items-start justify-between rounded-xl border border-maroon/20 bg-white/70 p-4">
                  <div>
                    <p className="font-semibold text-maroon">{c.title}</p>
                    <p className="text-xs text-maroon/75">{new Date(c.startsAt).toLocaleString()}</p>
                    <p className="mt-1 text-xs font-medium text-maroon">{c.venueName}</p>
                    {c.venueAddress && <p className="text-xs text-maroon/70">{c.venueAddress}</p>}
                  </div>
                  <div className="flex gap-1">
                    <button type="button" onClick={() => openEditCeremony(c)} className="rounded-lg p-1.5 text-maroon hover:bg-maroon/10">
                      <Pencil className="h-4 w-4" />
                    </button>
                    <button
                      type="button"
                      onClick={() => setCeremonies((prev) => prev.filter((x) => x.id !== c.id))}
                      className="rounded-lg p-1.5 text-maroon hover:bg-maroon/10"
                    >
                      <Trash2 className="h-4 w-4" />
                    </button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {/* Step 4: Final Review */}
      {step === 3 && (
        <div className="mt-6 space-y-4">
          <div className="card p-5">
            <div className="flex items-center justify-between">
              <h3 className="font-display text-base font-bold text-maroon">Invitation & Couple</h3>
              <button type="button" onClick={() => setStep(0)} className="text-xs font-semibold text-maroon underline">
                Edit
              </button>
            </div>
            <p className="mt-2 font-display text-lg font-bold text-maroon">
              {brideName} & {groomName}
            </p>
            <p className="text-xs text-maroon/80">
              City: {city} • Mobile: {contactMobile}
            </p>
            {welcomeNote && <p className="mt-2 text-xs text-maroon/75">{welcomeNote}</p>}
            {cardFileName && <p className="mt-2 text-xs font-medium text-maroon">Invitation: {cardFileName}</p>}
          </div>

          <div className="card p-5">
            <div className="flex items-center justify-between">
              <h3 className="font-display text-base font-bold text-maroon">Couple Media</h3>
              <button type="button" onClick={() => setStep(1)} className="text-xs font-semibold text-maroon underline">
                Edit
              </button>
            </div>
            <p className="mt-2 text-xs text-maroon/80">Cover Photo: {coverPhotoUrl ? "Uploaded" : "Not provided (optional)"}</p>
            <p className="text-xs text-maroon/80">Wedding Video: {videoFileName ?? "Not provided (optional)"}</p>
          </div>

          <div className="card p-5">
            <div className="flex items-center justify-between">
              <h3 className="font-display text-base font-bold text-maroon">Ceremonies ({ceremonies.length})</h3>
              <button type="button" onClick={() => setStep(2)} className="text-xs font-semibold text-maroon underline">
                Edit
              </button>
            </div>
            <div className="mt-3 space-y-2.5">
              {ceremonies.map((c) => (
                <div key={c.id} className="rounded-lg border border-maroon/15 bg-white/60 p-3 text-xs">
                  <p className="font-semibold text-maroon">{c.title}</p>
                  <p className="text-maroon/75">{new Date(c.startsAt).toLocaleString()}</p>
                  <p className="text-maroon/80">
                    {c.venueName}
                    {c.venueAddress ? ` — ${c.venueAddress}` : ""}
                  </p>
                </div>
              ))}
            </div>
          </div>
        </div>
      )}

      {error && <p className="mt-4 text-sm font-medium text-maroon">{error}</p>}

      <div className="mt-6 flex items-center justify-between gap-3">
        {step > 0 ? (
          <button type="button" onClick={() => setStep((s) => s - 1)} className="btn-ghost" disabled={submitMutation.isPending}>
            Back
          </button>
        ) : (
          <span />
        )}
        {step < 3 ? (
          <button type="button" onClick={handleNext} className="btn-primary">
            Next
          </button>
        ) : (
          <button type="button" onClick={() => submitMutation.mutate()} disabled={submitMutation.isPending} className="btn-primary">
            {submitMutation.isPending ? "Submitting…" : "Submit for Admin Approval"}
          </button>
        )}
      </div>

      {showMapPicker && (
        <OsmLocationPicker
          initial={{ name: cVenueName, address: cVenueAddress, lat: cLat, lng: cLng }}
          onConfirm={(loc) => {
            if (!cVenueName.trim()) setCVenueName(loc.name);
            setCVenueAddress(loc.address);
            setCVenueMapsUrl(loc.osmUrl);
            setCLat(loc.lat);
            setCLng(loc.lng);
            setShowMapPicker(false);
          }}
          onClose={() => setShowMapPicker(false)}
        />
      )}
    </div>
  );
}

export default function RegisterPage() {
  return (
    <RequireAuth>
      <RegisterWizard />
    </RequireAuth>
  );
}
