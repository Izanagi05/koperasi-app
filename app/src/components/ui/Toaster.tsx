import { CheckCircle2, XCircle } from "lucide-react";
import { useToast } from "@/store/toast";

export default function Toaster() {
  const { message, error } = useToast();
  if (!message) return null;
  const Icon = error ? XCircle : CheckCircle2;
  return (
    <div className={`fixed bottom-6 right-6 z-[60] flex items-center gap-3 rounded-xl px-4 py-3 text-sm text-white shadow-lg ${error ? "bg-red-600" : "bg-slate-900"}`}>
      <Icon size={18} />{message}
    </div>
  );
}
