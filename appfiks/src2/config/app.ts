import type { SessionUser } from "@/types/auth";

// User dummy selama belum ada backend. Ubah role untuk melihat sidebar berubah.
export const DEV_USER: SessionUser = {
  id: "dev-1",
  nama: "User Dev",
  role: "ketua",
};
