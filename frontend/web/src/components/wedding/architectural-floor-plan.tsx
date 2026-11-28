"use client";

import { DraftingCompass } from "lucide-react";
import type { ReactNode } from "react";

export interface ArchitecturalRoom {
  key: string;
  name: string;
  sft: number;
  fundedSft?: number;
  heldSft?: number;
  cells?: string;
  donors?: Record<string, string>;
  startIndex?: number;
}

function RoomCellGrid({ room, isLarge }: { room: ArchitecturalRoom; isLarge: boolean }) {
  const totalCells = Math.max(6, Math.min(isLarge ? 36 : 24, Math.round(room.sft / 10) || 8));
  const rawCells = room.cells ? room.cells.split("") : [];
  const fundedCount = room.fundedSft ?? 0;
  const heldCount = room.heldSft ?? 0;

  const displayCells = Array.from({ length: totalCells }, (_, i) => {
    if (rawCells.length > 0) {
      const mappedIdx = Math.min(rawCells.length - 1, Math.floor((i / totalCells) * rawCells.length));
      return rawCells[mappedIdx];
    }
    const ratio = (i + 0.5) / totalCells;
    const fundedRatio = room.sft > 0 ? fundedCount / room.sft : 0;
    const heldRatio = room.sft > 0 ? (fundedCount + heldCount) / room.sft : 0;
    if (ratio <= fundedRatio) return "F";
    if (ratio <= heldRatio) return "H";
    return "O";
  });

  const cols = isLarge ? (totalCells <= 18 ? 6 : 8) : totalCells <= 9 ? 3 : totalCells <= 16 ? 4 : 5;

  return (
    <div
      className="grid gap-1.5 p-2.5"
      style={{ gridTemplateColumns: `repeat(${cols}, minmax(0, 1fr))` }}
    >
      {displayCells.map((c, i) => {
        const isFunded = c === "F";
        const isHeld = c === "H";
        const isPartial = c === "P";
        return (
          <div
            key={i}
            className={`relative flex aspect-square items-center justify-center rounded-[5px] transition-all duration-300 ${
              isFunded
                ? "bg-gradient-to-br from-[#83152E] to-[#4A0A18] shadow-[inset_0_1px_1px_rgba(255,255,255,0.25),0_1px_2px_rgba(74,10,24,0.25)]"
                : isHeld
                  ? "tile-held bg-gradient-to-br from-[#FFE082] to-[#FEC40B] shadow-xs"
                  : isPartial
                    ? "bg-gradient-to-br from-[#83152E]/50 to-[#4A0A18]/40"
                    : "border border-[#D8CABD]/80 bg-[#EFE7DF]/85"
            }`}
          >
            {isFunded && <span className="h-1 w-1 rounded-full bg-[#FDF0D6]/85" />}
          </div>
        );
      })}
    </div>
  );
}

export function ArchitecturalFloorPlan({
  rooms,
  title = "Floor Plan Visualizer",
  subtitle,
  onSelect,
  selectedKey,
  compact = false,
  footer,
}: {
  rooms: ArchitecturalRoom[];
  title?: string;
  subtitle?: string;
  onSelect?: (room: ArchitecturalRoom) => void;
  selectedKey?: string | null;
  compact?: boolean;
  footer?: ReactNode;
}) {
  const totalSft = rooms.reduce((s, r) => s + r.sft, 0);
  const totalFunded = rooms.reduce((s, r) => s + (r.fundedSft ?? 0), 0);
  const progress = totalSft > 0 ? Math.min(1, totalFunded / totalSft) : 0;
  const pct = Math.round(progress * 100);

  return (
    <div className="rounded-3xl border border-maroon/20 bg-gradient-to-b from-[#FCF7F0] to-[#F6ECE0] p-5 shadow-[0_12px_36px_-18px_rgba(74,10,24,0.22)]">
      {/* Header */}
      <div className="mb-3 flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <span className="flex h-9 w-9 items-center justify-center rounded-xl border border-maroon/15 bg-white text-maroon shadow-xs">
            <DraftingCompass className="h-4.5 w-4.5" />
          </span>
          <div>
            <p className="font-display text-base font-bold tracking-wide text-maroon">{title}</p>
            {subtitle && <p className="text-xs text-maroon/70">{subtitle}</p>}
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <span className="rounded-full border border-maroon/20 bg-white px-3 py-1 text-xs font-bold text-maroon shadow-2xs">
            {totalFunded > 0 ? `${totalFunded.toLocaleString("en-IN")} / ${totalSft.toLocaleString("en-IN")} sq.ft.` : `${totalSft.toLocaleString("en-IN")} sq.ft.`}
          </span>
          {totalFunded > 0 && (
            <span className="rounded-full bg-[#6B0E23] px-2.5 py-1 text-[11px] font-bold text-[#FDF0D6]">
              {pct}% Gifted
            </span>
          )}
        </div>
      </div>

      {/* Legend */}
      <div className="mb-3 flex flex-wrap items-center gap-4 text-[11px] font-medium text-maroon/75">
        <span className="flex items-center gap-1.5">
          <span className="inline-flex h-3 w-3 items-center justify-center rounded-[3px] bg-gradient-to-br from-[#83152E] to-[#4A0A18]">
            <span className="h-1 w-1 rounded-full bg-[#FDF0D6]/85" />
          </span>
          Gifted
        </span>
        <span className="flex items-center gap-1.5">
          <span className="inline-block h-3 w-3 rounded-[3px] bg-[#FEC40B]" />
          In Progress
        </span>
        <span className="flex items-center gap-1.5">
          <span className="inline-block h-3 w-3 rounded-[3px] border border-[#D8CABD] bg-[#EFE7DF]" />
          Available
        </span>
      </div>

      {/* Blueprint Grid Canvas */}
      <div
        className="rounded-2xl border border-maroon/20 bg-[#FDF9F3] p-3.5 shadow-inner"
        style={{
          backgroundImage:
            "linear-gradient(to right, rgba(115, 19, 40, 0.045) 1px, transparent 1px), linear-gradient(to bottom, rgba(115, 19, 40, 0.045) 1px, transparent 1px)",
          backgroundSize: "18px 18px",
        }}
      >
        <div className={`grid gap-3 ${compact ? "grid-cols-2" : "grid-cols-2 sm:grid-cols-3"}`}>
          {rooms.map((room, idx) => {
            const isLarge = room.sft >= 260 || rooms.length === 1;
            const full = (room.fundedSft ?? 0) >= room.sft && room.sft > 0;
            const selected = selectedKey === room.key;
            const fundedPct = room.sft > 0 ? Math.round(((room.fundedSft ?? 0) / room.sft) * 100) : 0;

            const inner = (
              <div
                className={`group relative flex h-full min-h-[118px] flex-col justify-center overflow-hidden rounded-xl border-[2.5px] bg-[#FAF4EC]/90 transition-all duration-200 ${
                  selected
                    ? "border-[#FEC40B] shadow-[0_0_0_3px_rgba(254,196,11,0.35)]"
                    : "border-[#580A1C] shadow-[0_3px_10px_-4px_rgba(74,10,24,0.18)]"
                } ${onSelect && !full ? "hover:-translate-y-0.5 hover:shadow-[0_10px_22px_-8px_rgba(74,10,24,0.28)]" : ""}`}
              >
                {/* Architectural door-gap + subtle quarter-circle swing arc */}
                <span
                  aria-hidden
                  className={`pointer-events-none absolute bg-[#FDF9F3] ${
                    idx % 2 === 0
                      ? "top-1/3 -right-[3px] h-5 w-[6px]"
                      : "-bottom-[3px] left-1/3 h-[6px] w-5"
                  }`}
                />
                <svg
                  aria-hidden
                  viewBox="0 0 20 20"
                  className={`pointer-events-none absolute h-4 w-4 text-[#580A1C]/35 ${
                    idx % 2 === 0 ? "top-1/3 right-0" : "bottom-0 left-1/3"
                  }`}
                >
                  <path d="M 20 0 A 20 20 0 0 0 0 20" fill="none" stroke="currentColor" strokeWidth="1.5" strokeDasharray="2 2" />
                </svg>

                <RoomCellGrid room={room} isLarge={isLarge} />

                {/* Floating luxury pill — stacked so full room name is always visible */}
                <div className="pointer-events-none absolute inset-0 flex items-center justify-center p-2">
                  <div className="flex max-w-[92%] flex-col items-center gap-0.5 rounded-2xl border border-maroon/15 bg-white/95 px-2.5 py-1.5 text-center shadow-[0_4px_14px_rgba(74,10,24,0.16)] backdrop-blur-xs transition group-hover:scale-[1.03]">
                    <span className="text-[11px] font-bold leading-tight text-maroon">{room.name}</span>
                    <span className="rounded-full bg-[#F3E7DA] px-2 py-0.5 text-[9.5px] font-bold text-maroon">
                      {room.fundedSft !== undefined && room.fundedSft > 0
                        ? `${room.fundedSft}/${room.sft} sf`
                        : `${room.sft} sf`}
                    </span>
                  </div>
                </div>

                {full && (
                  <span className="absolute top-2 right-2 rounded-full bg-gradient-to-r from-[#FFE082] to-[#FEC40B] px-2 py-0.5 text-[9.5px] font-bold text-maroon shadow-xs">
                    100% Gifted
                  </span>
                )}
                {!full && fundedPct > 0 && (
                  <span className="absolute top-2 right-2 rounded-full bg-white/95 px-2 py-0.5 text-[9.5px] font-bold text-maroon shadow-xs">
                    {fundedPct}%
                  </span>
                )}
              </div>
            );

            return onSelect ? (
              <button
                key={room.key}
                type="button"
                disabled={full}
                onClick={() => onSelect(room)}
                className={`text-left disabled:cursor-default ${isLarge ? "col-span-2 sm:col-span-2" : ""}`}
              >
                {inner}
              </button>
            ) : (
              <div key={room.key} className={isLarge ? "col-span-2 sm:col-span-2" : ""}>
                {inner}
              </div>
            );
          })}
        </div>
      </div>

      {/* Bottom Progress Bar */}
      <div className="mt-4">
        <div className="h-2.5 w-full overflow-hidden rounded-full bg-maroon/12 p-0.5">
          <div
            className="h-full rounded-full bg-gradient-to-r from-[#83152E] via-[#6B0E23] to-[#FEC40B] transition-all duration-500"
            style={{ width: `${pct}%` }}
          />
        </div>
        {footer}
      </div>
    </div>
  );
}
