
import { useCallback, useEffect, useRef, useState } from "react";
import { useLocation, useNavigate } from "react-router-dom";
import {
  LANDING_SECTION_BY_PATH,
  normalizeLandingPath,
} from "@/config/routes";

import About from "@/components/landing/About";
import ActivityGallery from "@/components/landing/ActivityGallery";
import ContactOfficeSection from "@/components/landing/ContactOfficeSection";
import CTASection from "@/components/landing/CTASection";
import FAQ from "@/components/landing/FAQ";
import Footer from "@/components/landing/Footer";
import Hero from "@/components/landing/Hero";
import HowItWorks from "@/components/landing/HowItWorks";
import PinjamanCalculatorSection from "@/components/landing/LoanCalculatorSection";
import Navbar from "@/components/landing/Navbar";
import Services from "@/components/landing/Services";
import TrustPillars from "@/components/landing/TrustPillars";
import { SEOHead } from "@/components/landing/SEOHead";

import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { ambilKontenCmsPublik } from "@/store/slices/cmsSlice";
import { PublicLandingSkeleton } from "@/components/ui/Skeleton";

type PublicPage = "home" | "login" | "register";

export default function LandingPage() {
  const navigate = useNavigate();
  const location = useLocation();
  const dispatch = useAppDispatch();
  const kontenPublik = useAppSelector((state) => state.cms.kontenPublik);
  const memuatKontenPublik = useAppSelector(
    (state) => state.cms.memuatKontenPublik,
  );

  const initialScrollDoneRef = useRef(false);
  const [currentPath, setCurrentPath] = useState(
    normalizeLandingPath(location.pathname),
  );

  const scrollToSectionSelector = useCallback((selector: string, duration = 1.0) => {
    const lenis = (window as unknown as {
      lenis?: {
        scrollTo: (
          target: number | Element,
          opts?: { offset?: number; duration?: number },
        ) => void;
      };
    }).lenis;

    if (!selector || selector === "#" || selector === "#hero") {
      if (lenis?.scrollTo) {
        lenis.scrollTo(0, { duration });
      } else {
        window.scrollTo({ top: 0, behavior: "smooth" });
      }
      return;
    }

    const targetElement = document.querySelector(selector);
    if (!targetElement) return;

    if (lenis?.scrollTo) {
      lenis.scrollTo(targetElement, { offset: -70, duration });
    } else {
      targetElement.scrollIntoView({ behavior: "smooth" });
    }
  }, []);

  // Ambil konten CMS publik terbaru setiap kali halaman landing page dibuka.
  useEffect(() => {
    void dispatch(ambilKontenCmsPublik({ paksa: true }));
  }, [dispatch]);

  // Sinkronisasi pathname dari React Router.
  useEffect(() => {
    setCurrentPath(normalizeLandingPath(location.pathname));
  }, [location.pathname]);

  // Saat halaman di-reload atau dibuka langsung lewat URL section (mis. /tentang-koperasi),
  // arahkan scroll ke section tujuan setelah konten landing selesai dirender.
  useEffect(() => {
    if (initialScrollDoneRef.current) return;
    if (memuatKontenPublik && !kontenPublik) return;

    const normalizedPath = normalizeLandingPath(location.pathname);
    const targetSelector =
      LANDING_SECTION_BY_PATH[normalizedPath] || location.hash || "";

    initialScrollDoneRef.current = true;

    if (!targetSelector || targetSelector === "#hero") return;

    const timer = window.setTimeout(() => {
      scrollToSectionSelector(targetSelector, 0.9);
    }, 80);

    return () => window.clearTimeout(timer);
  }, [memuatKontenPublik, kontenPublik, location.pathname, location.hash, scrollToSectionSelector]);

  // Sinkronisasi clean URL dari Navbar dan tombol Back/Forward browser.
  useEffect(() => {
    const handleCleanRouteChange = () => {
      setCurrentPath(normalizeLandingPath(window.location.pathname));
    };

    const handlePopState = () => {
      const nextPath = normalizeLandingPath(window.location.pathname);
      setCurrentPath(nextPath);
      const targetSelector =
        LANDING_SECTION_BY_PATH[nextPath] || window.location.hash || "#hero";
      window.setTimeout(() => {
        scrollToSectionSelector(targetSelector, 0.85);
      }, 40);
    };

    window.addEventListener("cleanroutechange", handleCleanRouteChange);
    window.addEventListener("popstate", handlePopState);

    return () => {
      window.removeEventListener("cleanroutechange", handleCleanRouteChange);
      window.removeEventListener("popstate", handlePopState);
    };
  }, [scrollToSectionSelector]);

  const handleNavigate = (page: PublicPage) => {
    switch (page) {
      case "home":
        navigate("/");
        break;

      case "login":
        navigate("/login");
        break;

      case "register":
        navigate("/register");
        break;
    }
  };

  if (memuatKontenPublik && !kontenPublik) {
    return <PublicLandingSkeleton />;
  }

  return (
    <div className="min-h-screen bg-[#F7F8F5] text-[#17211C]">
      {/* SEO Metadata & Schema.org */}
      <SEOHead currentPath={currentPath} />

      <Navbar onNavigate={handleNavigate} />

      <main>
        <Hero onNavigate={handleNavigate} />
        <TrustPillars />
        <About />
        <Services />
        <ActivityGallery />
        <PinjamanCalculatorSection onNavigate={handleNavigate} />
        <HowItWorks onNavigate={handleNavigate} />
        <ContactOfficeSection />
        <CTASection onNavigate={handleNavigate} />
        <FAQ />
      </main>

      <Footer onNavigate={handleNavigate} />
    </div>
  );
}
