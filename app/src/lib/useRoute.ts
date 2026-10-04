import { useEffect, useState } from "react";
const read = () => location.hash.slice(1) || "dashboard";
/** Router hash sederhana (tanpa dependensi tambahan). */
export function useRoute(): [string, (r: string) => void] {
  const [route, setRoute] = useState(read);
  useEffect(() => {
    const h = () => setRoute(read());
    window.addEventListener("hashchange", h);
    return () => window.removeEventListener("hashchange", h);
  }, []);
  return [
    route,
    (r: string) => {
      location.hash = r;
    },
  ];
}
