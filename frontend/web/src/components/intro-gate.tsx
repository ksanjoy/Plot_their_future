"use client";

import { useEffect, useState } from "react";

const SEEN = "ptf.introSeen";

interface IntroSlide {
  badge: string;
  title: string;
  subtitle: string;
  quote?: string;
  features?: { title: string; body: string }[];
}

const SLIDES: IntroSlide[] = [
  {
    badge: "What is PlotTheirFuture?",
    title: "The wedding gift that becomes their forever.",
    subtitle:
      "PlotTheirFuture is India’s first digital wedding gift registry built around the one dream every couple shares: a home of their own. Instead of temporary, forgotten presents, loved ones contribute toward the permanent foundation of your new beginning.",
    quote: "“Celebrate the wedding. Build the future.”",
  },
  {
    badge: "For the Couple",
    title: "Your wedding, your way. Your future, together.",
    subtitle:
      "Create a personalized digital wedding space, invite your loved ones, and give them a deeply meaningful way to contribute to your first home.",
    features: [
      { title: "Custom Wedding Microsite", body: "Build and personalize your unique wedding space in minutes." },
      { title: "Smart Digital Invites", body: "Create and share beautiful digital invitation cards and video invites." },
      { title: "Seamless RSVP Manager", body: "Send digital invites, track RSVPs, and manage guest responses in real time." },
      { title: "Guest Logistics Hub", body: "Easily collect guest details, stay preferences, and dietary requirements." },
      { title: "Gift-a-Square-Foot Registry", body: "Choose your future home and map it out on a digital grid of square feet." },
      { title: "Collective Gifting & Tracking", body: "Enable loved ones to gift square feet toward your down payment and view contributions live." },
    ],
  },
  {
    badge: "For the Guest",
    title: "Don’t just attend their wedding. Be part of their foundation.",
    subtitle: "Celebrate the couple you love and leave an indelible mark on the life they are building together.",
    features: [
      { title: "Digital Invitation Access", body: "Receive invitations and explore the wedding details in one central hub." },
      { title: "Gift-a-Square-Foot", body: "Directly fund their future home by choosing to gift 1, 5, 10, or more square feet." },
      { title: "Interactive Digital Grid", body: "Select the exact square footage you want to gift and see it unlock on their registry." },
      { title: "Personal Blessings & Photos", body: "Leave warm wishes, digital messages, and upload photos directly to the couple." },
    ],
    quote: "“Because sometimes, the best wedding gift isn’t something you give them. It’s a home you help them build.”",
  },
];

export function IntroGate() {
  const [open, setOpen] = useState(false);
  const [step, setStep] = useState(0);

  useEffect(() => {
    if (!localStorage.getItem(SEEN)) setOpen(true);
  }, []);

  if (!open) return null;
  const current = SLIDES[step];
  const last = step >= SLIDES.length - 1;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-maroon/80 p-4 backdrop-blur-xs">
      <div className="card max-h-[90vh] w-full max-w-2xl overflow-y-auto p-6 md:p-8">
        <div className="flex items-center justify-between">
          <p className="text-xs font-semibold tracking-[0.25em] text-maroon uppercase">{current.badge}</p>
          <span className="text-xs font-semibold text-maroon/65">
            {step + 1} / {SLIDES.length}
          </span>
        </div>

        <h2 className="mt-2 font-display text-2xl font-bold text-maroon">{current.title}</h2>
        <p className="mt-2 text-sm leading-relaxed text-maroon/80">{current.subtitle}</p>

        {current.features && (
          <div className="mt-4 grid gap-2.5 sm:grid-cols-2">
            {current.features.map((f) => (
              <div key={f.title} className="rounded-xl border border-maroon/15 bg-white/70 p-3">
                <p className="text-xs font-bold text-maroon">{f.title}</p>
                <p className="mt-0.5 text-xs text-maroon/75">{f.body}</p>
              </div>
            ))}
          </div>
        )}

        {current.quote && (
          <p className="mt-4 rounded-xl border border-gold/40 bg-gold/15 p-3 font-serif text-sm italic text-maroon">
            {current.quote}
          </p>
        )}

        <div className="mt-6 flex items-center justify-between">
          <button
            className="text-sm font-medium text-maroon/75 hover:text-maroon"
            onClick={() => {
              if (step > 0) setStep((n) => n - 1);
              else {
                localStorage.setItem(SEEN, "1");
                setOpen(false);
              }
            }}
          >
            {step > 0 ? "Back" : "Skip"}
          </button>
          <button
            className="btn-primary"
            onClick={() => {
              if (!last) setStep((n) => n + 1);
              else {
                localStorage.setItem(SEEN, "1");
                setOpen(false);
              }
            }}
          >
            {last ? "Get started" : "Next"}
          </button>
        </div>
      </div>
    </div>
  );
}
