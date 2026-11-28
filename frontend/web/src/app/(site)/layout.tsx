import { Suspense } from "react";
import { IntroGate } from "@/components/intro-gate";
import { SiteFooter, SiteHeader, SiteHeaderFallback } from "@/components/site-header";

export default function SiteLayout({ children }: LayoutProps<"/">) {
  return (
    <>
      <Suspense fallback={<SiteHeaderFallback />}>
        <SiteHeader />
      </Suspense>
      <Suspense fallback={null}>
        <IntroGate />
      </Suspense>
      <main className="flex flex-1 flex-col">
        <Suspense fallback={null}>{children}</Suspense>
      </main>
      <SiteFooter />
    </>
  );
}
