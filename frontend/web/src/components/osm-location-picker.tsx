"use client";

import { useEffect, useRef, useState } from "react";
import { Loader2, LocateFixed, MapPin, Search, X } from "lucide-react";

export interface PickedOsmLocation {
  name: string;
  address: string;
  lat: number;
  lng: number;
  osmUrl: string;
}

interface NominatimItem {
  display_name: string;
  name?: string;
  lat: string;
  lon: string;
}

type LeafletLib = {
  map: (el: HTMLElement, opts?: Record<string, unknown>) => LeafletMap;
  tileLayer: (url: string, opts?: Record<string, unknown>) => { addTo: (m: LeafletMap) => void };
  marker: (coords: [number, number], opts?: Record<string, unknown>) => LeafletMarker;
};

type LeafletMap = {
  setView: (coords: [number, number], zoom: number) => LeafletMap;
  on: (ev: string, fn: (e: { latlng: { lat: number; lng: number } }) => void) => void;
  remove: () => void;
};

type LeafletMarker = {
  addTo: (m: LeafletMap) => LeafletMarker;
  setLatLng: (coords: [number, number]) => void;
  on: (ev: string, fn: () => void) => void;
  getLatLng: () => { lat: number; lng: number };
};

export function OsmLocationPicker({
  initial,
  onConfirm,
  onClose,
}: {
  initial?: Partial<PickedOsmLocation>;
  onConfirm: (loc: PickedOsmLocation) => void;
  onClose: () => void;
}) {
  const mapEl = useRef<HTMLDivElement | null>(null);
  const mapRef = useRef<LeafletMap | null>(null);
  const markerRef = useRef<LeafletMarker | null>(null);

  const [lat, setLat] = useState(initial?.lat ?? 17.385);
  const [lng, setLng] = useState(initial?.lng ?? 78.4867);
  const [name, setName] = useState(initial?.name ?? "");
  const [address, setAddress] = useState(initial?.address ?? "");
  const [query, setQuery] = useState("");
  const [searching, setSearching] = useState(false);
  const [reversing, setReversing] = useState(false);
  const [locating, setLocating] = useState(false);
  const [results, setResults] = useState<NominatimItem[]>([]);
  const [mapReady, setMapReady] = useState(false);

  function goToLiveLocation() {
    if (typeof navigator === "undefined" || !navigator.geolocation) return;
    setLocating(true);
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const nextLat = pos.coords.latitude;
        const nextLng = pos.coords.longitude;
        setLat(nextLat);
        setLng(nextLng);
        mapRef.current?.setView([nextLat, nextLng], 16);
        markerRef.current?.setLatLng([nextLat, nextLng]);
        void reverseGeocode(nextLat, nextLng);
        setLocating(false);
      },
      () => setLocating(false),
      { enableHighAccuracy: true, timeout: 8000 },
    );
  }

  async function reverseGeocode(nextLat: number, nextLng: number) {
    setReversing(true);
    try {
      const res = await fetch(
        `https://nominatim.openstreetmap.org/reverse?format=json&lat=${nextLat}&lon=${nextLng}`,
      );
      if (!res.ok) return;
      const data = (await res.json()) as { display_name?: string; name?: string };
      if (data.display_name) {
        setAddress(data.display_name);
        setName(data.name?.trim() || data.display_name.split(",")[0].trim());
      }
    } catch {
      // Fallback to coordinates if offline
    } finally {
      setReversing(false);
    }
  }

  useEffect(() => {
    const t = setTimeout(async () => {
      const q = query.trim();
      if (q.length < 2) {
        setResults([]);
        return;
      }
      setSearching(true);
      try {
        const res = await fetch(
          `https://nominatim.openstreetmap.org/search?format=json&addressdetails=1&countrycodes=in&limit=6&q=${encodeURIComponent(q)}`,
        );
        if (res.ok) {
          setResults((await res.json()) as NominatimItem[]);
        }
      } catch {
        // Ignore network errors
      } finally {
        setSearching(false);
      }
    }, 400);
    return () => clearTimeout(t);
  }, [query]);

  useEffect(() => {
    let cancelled = false;

    function initLeaflet() {
      const L = (window as unknown as { L?: LeafletLib }).L;
      if (!L || !mapEl.current || mapRef.current) return;
      const map = L.map(mapEl.current).setView([lat, lng], 15);
      L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
        attribution: "&copy; OpenStreetMap contributors",
        maxZoom: 19,
      }).addTo(map);
      const marker = L.marker([lat, lng], { draggable: true }).addTo(map);
      marker.on("dragend", () => {
        const pos = marker.getLatLng();
        setLat(pos.lat);
        setLng(pos.lng);
        reverseGeocode(pos.lat, pos.lng);
      });
      map.on("click", (e) => {
        marker.setLatLng([e.latlng.lat, e.latlng.lng]);
        setLat(e.latlng.lat);
        setLng(e.latlng.lng);
        reverseGeocode(e.latlng.lat, e.latlng.lng);
      });
      mapRef.current = map;
      markerRef.current = marker;
      setMapReady(true);
      if (initial?.lat === undefined || initial?.lng === undefined) {
        goToLiveLocation();
      }
    }

    const w = window as unknown as { L?: LeafletLib };
    if (w.L) {
      initLeaflet();
    } else {
      if (!document.getElementById("leaflet-css")) {
        const link = document.createElement("link");
        link.id = "leaflet-css";
        link.rel = "stylesheet";
        link.href = "https://unpkg.com/leaflet@1.9.4/dist/leaflet.css";
        document.head.appendChild(link);
      }
      const script = document.createElement("script");
      script.src = "https://unpkg.com/leaflet@1.9.4/dist/leaflet.js";
      script.async = true;
      script.onload = () => {
        if (!cancelled) initLeaflet();
      };
      document.body.appendChild(script);
    }

    return () => {
      cancelled = true;
      mapRef.current?.remove();
      mapRef.current = null;
      markerRef.current = null;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  function selectResult(item: NominatimItem) {
    const nextLat = parseFloat(item.lat);
    const nextLng = parseFloat(item.lon);
    const shortName = item.name?.trim() || item.display_name.split(",")[0].trim();
    setLat(nextLat);
    setLng(nextLng);
    setName(shortName);
    setAddress(item.display_name);
    setResults([]);
    setQuery(shortName);
    mapRef.current?.setView([nextLat, nextLng], 16);
    markerRef.current?.setLatLng([nextLat, nextLng]);
  }

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-maroon/50 p-4 backdrop-blur-xs">
      <div className="card w-full max-w-2xl overflow-hidden bg-ivory p-5">
        <div className="mb-3 flex items-center justify-between">
          <div>
            <h3 className="font-display text-lg font-bold text-maroon">Pick Location</h3>
            <p className="text-xs text-maroon/70">Search for a venue or click/drag the pin on the map.</p>
          </div>
          <button type="button" onClick={onClose} className="rounded-full p-1.5 text-maroon hover:bg-maroon/10">
            <X className="h-5 w-5" />
          </button>
        </div>

        <div className="relative mb-3">
          <Search className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-maroon/50" />
          <input
            type="text"
            className="input pl-9 pr-9"
            placeholder="Search venue, convention hall, hotel, or landmark…"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
          />
          {searching && <Loader2 className="absolute top-1/2 right-3 h-4 w-4 -translate-y-1/2 animate-spin text-maroon" />}
          {results.length > 0 && (
            <div className="card absolute z-20 mt-1 max-h-52 w-full overflow-y-auto divide-y divide-maroon/10 bg-ivory shadow-lg">
              {results.map((r, idx) => (
                <button
                  key={`${r.lat}-${r.lon}-${idx}`}
                  type="button"
                  onClick={() => selectResult(r)}
                  className="flex w-full items-start gap-2 px-3 py-2.5 text-left text-xs hover:bg-gold/25"
                >
                  <MapPin className="mt-0.5 h-3.5 w-3.5 shrink-0 text-maroon" />
                  <div>
                    <p className="font-semibold text-maroon">{r.name || r.display_name.split(",")[0]}</p>
                    <p className="line-clamp-1 text-maroon/70">{r.display_name}</p>
                  </div>
                </button>
              ))}
            </div>
          )}
        </div>

        <div className="relative h-72 w-full overflow-hidden rounded-xl border border-maroon/20 bg-maroon/5">
          <div ref={mapEl} className="h-full w-full" />
          <button
            type="button"
            onClick={goToLiveLocation}
            disabled={locating}
            title="Move to my live location"
            className="absolute right-3 bottom-3 z-[400] flex items-center gap-1.5 rounded-xl border border-maroon/25 bg-ivory px-3 py-2 text-xs font-semibold text-maroon shadow-md hover:bg-gold/30 disabled:opacity-60"
          >
            {locating ? <Loader2 className="h-4 w-4 animate-spin" /> : <LocateFixed className="h-4 w-4" />}
            {locating ? "Locating…" : "My Location"}
          </button>
          {!mapReady && (
            <div className="absolute inset-0 flex items-center justify-center text-xs text-maroon/70">
              Loading map…
            </div>
          )}
        </div>

        <div className="mt-3 rounded-xl border border-maroon/15 bg-white/60 p-3 text-xs">
          <p className="font-semibold text-maroon">
            {reversing ? "Fetching address…" : name || "Selected Pin"}
          </p>
          <p className="text-maroon/75">{address || `${lat.toFixed(5)}, ${lng.toFixed(5)}`}</p>
        </div>

        <div className="mt-4 flex justify-end gap-2">
          <button type="button" onClick={onClose} className="btn-ghost">
            Cancel
          </button>
          <button
            type="button"
            onClick={() =>
              onConfirm({
                name: name || "Selected Venue",
                address: address || `${lat.toFixed(5)}, ${lng.toFixed(5)}`,
                lat,
                lng,
                osmUrl: `https://www.openstreetmap.org/?mlat=${lat}&mlon=${lng}#map=16/${lat}/${lng}`,
              })
            }
            className="btn-primary"
          >
            Confirm Location
          </button>
        </div>
      </div>
    </div>
  );
}
