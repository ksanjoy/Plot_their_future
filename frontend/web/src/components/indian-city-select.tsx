"use client";

import { useMemo, useState } from "react";
import { ChevronDown, MapPin, Search, X } from "lucide-react";
import { INDIAN_CITIES } from "@/lib/indian-cities";

export function IndianCitySelect({ value, onChange }: { value: string; onChange: (city: string) => void }) {
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState("");

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return q ? INDIAN_CITIES.filter((c) => c.toLowerCase().includes(q)) : INDIAN_CITIES;
  }, [query]);

  return (
    <div className="relative">
      <button
        type="button"
        onClick={() => setOpen((o) => !o)}
        className="input flex items-center justify-between text-left"
      >
        <span className={`flex items-center gap-2 ${value ? "text-maroon" : "text-maroon/50"}`}>
          <MapPin className="h-4 w-4 shrink-0 opacity-70" />
          {value || "Select Indian city"}
        </span>
        <ChevronDown className="h-4 w-4 shrink-0 opacity-60" />
      </button>

      {open && (
        <div className="card absolute z-30 mt-1.5 w-full overflow-hidden p-2 shadow-xl">
          <div className="relative mb-2">
            <Search className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-maroon/50" />
            <input
              type="text"
              autoFocus
              className="input py-2 pl-9 pr-8 text-xs"
              placeholder="Search Indian cities…"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
            />
            {query && (
              <button
                type="button"
                onClick={() => setQuery("")}
                className="absolute top-1/2 right-2.5 -translate-y-1/2 text-maroon/50 hover:text-maroon"
              >
                <X className="h-3.5 w-3.5" />
              </button>
            )}
          </div>
          <div className="max-h-56 overflow-y-auto divide-y divide-maroon/10">
            {filtered.length === 0 ? (
              <div className="p-3 text-center text-xs text-maroon/60">
                No matching city.
                {query.trim() && (
                  <button
                    type="button"
                    onClick={() => {
                      onChange(query.trim());
                      setOpen(false);
                    }}
                    className="ml-2 font-semibold text-maroon underline"
                  >
                    Use &ldquo;{query.trim()}&rdquo;
                  </button>
                )}
              </div>
            ) : (
              filtered.map((city) => (
                <button
                  key={city}
                  type="button"
                  onClick={() => {
                    onChange(city);
                    setOpen(false);
                    setQuery("");
                  }}
                  className={`flex w-full items-center justify-between px-3 py-2 text-left text-xs transition hover:bg-gold/25 ${
                    value === city ? "bg-gold/30 font-semibold" : ""
                  }`}
                >
                  <span>{city}</span>
                  {value === city && <span className="text-[10px] font-bold uppercase text-maroon">Selected</span>}
                </button>
              ))
            )}
          </div>
        </div>
      )}
    </div>
  );
}
