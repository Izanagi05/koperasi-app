import { create } from "zustand";

interface ToastState { message: string; error: boolean; show: (m: string, error?: boolean) => void; hide: () => void }
let timer: ReturnType<typeof setTimeout>;
export const useToast = create<ToastState>((set) => ({
  message: "", error: false,
  show: (message, error = false) => { clearTimeout(timer); set({ message, error }); timer = setTimeout(() => set({ message: "" }), 3200); },
  hide: () => set({ message: "" }),
}));
