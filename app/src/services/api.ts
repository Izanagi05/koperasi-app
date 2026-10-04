import axios, { type AxiosError } from "axios";

const API_URL = import.meta.env.VITE_API_URL;

// Instance axios untuk semua endpoint yang butuh login (token otomatis ditempel).
const apiAuth = axios.create();

apiAuth.interceptors.request.use((config) => {
  const token = localStorage.getItem("token");
  if (token) config.headers.Authorization = `Bearer ${token}`;
  return config;
});

apiAuth.interceptors.response.use(
  (response) => response,
  (error: AxiosError) => {
    // Token kedaluwarsa/tidak valid -> App.tsx mendengarkan event ini lalu logout.
    if (error.response?.status === 401) window.dispatchEvent(new Event("auth:expired"));
    return Promise.reject(error);
  },
);

/** Ambil pesan error dari BE ({ message }) atau dari axios. */
export const errMsg = (error: unknown): string => {
  const e = error as AxiosError<{ message?: string }> | undefined;
  return e?.response?.data?.message || e?.message || "Terjadi kesalahan pada server.";
};

export { API_URL };
export default apiAuth;
