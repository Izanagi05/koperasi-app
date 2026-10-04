import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, PencairanPinjaman, Pinjaman } from "@/types";

/** Isian form pencairan dari PencairanPage. */
export interface PencairanForm {
  nominal: number;
  tanggal: string;
  metode: string;
  ref?: string;
  catatan?: string;
}
export interface ProcessPencairanArgs {
  loan: Pinjaman;
  form: PencairanForm;
  userId: Id;
}
import pinjamanService, { fetchPinjaman } from "./pinjamanService";
import { postFinance } from "./transaksiKeuanganService";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const pencairanPinjamanService = {
  getAllPencairanPinjaman: async (): Promise<ApiResponse<PencairanPinjaman[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pencairan-pinjaman`);
      return response.data;
    } catch (error) {
      console.error("Error fetching pencairan pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  getPencairanPinjaman: async (id: Id): Promise<ApiResponse<PencairanPinjaman>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pencairan-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting pencairan pinjaman by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createPencairanPinjaman: async (data: Payload<PencairanPinjaman>): Promise<ApiResponse<PencairanPinjaman>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/pencairan-pinjaman`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating pencairan pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  updatePencairanPinjaman: async (id: Id, data: Payload<PencairanPinjaman>): Promise<ApiResponse<PencairanPinjaman>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/pencairan-pinjaman/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating pencairan pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  deletePencairanPinjaman: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/pencairan-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting pencairan pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default pencairanPinjamanService;

// ================================ THUNKS ================================
export const fetchPencairanPinjaman = createAsyncThunk("fetchPencairanPinjamanThunk", async () => {
  const response = await pencairanPinjamanService.getAllPencairanPinjaman();
  return response.data;
});

/** Catat pencairan, buat transaksi keuangan (+ kas), lalu ubah status pinjaman jadi Dicairkan. */
export const processPencairan = createAsyncThunk(
  "processPencairanThunk",
  async ({ loan, form, userId }: ProcessPencairanArgs, { dispatch }) => {
    const response = await pencairanPinjamanService.createPencairanPinjaman({
      id_pinjaman: loan.id_pinjaman,
      nominal: form.nominal,
      tanggal_pencairan: form.tanggal,
      metode_pembayaran: form.metode,
      nomor_referensi: form.ref || null,
      status: "Selesai",
      id_transaksi_keuangan: null,
      diproses_oleh: userId,
      catatan: form.catatan || null,
    });
    let rec = response.data;

    const trx = await postFinance({
      kode: "PJM-CLR",
      nominal: form.nominal,
      deskripsi: `Pencairan ${loan.nomor_pengajuan}`,
      jenis_referensi: "pencairan_pinjaman",
      id_referensi: rec.id_pencairan,
      userId,
    });
    if (trx) {
      const upd = await pencairanPinjamanService.updatePencairanPinjaman(rec.id_pencairan, {
        id_transaksi_keuangan: trx.id_transaksi_keuangan,
      });
      rec = upd.data;
    }

    await pinjamanService.updatePinjaman(loan.id_pinjaman, {
      status: "Dicairkan",
      dicairkan_pada: new Date().toISOString(),
      sisa_pinjaman: loan.total_kewajiban,
      diubah_oleh: userId,
    });
    await dispatch(fetchPinjaman());
    return rec;
  },
);

// ================================ SLICE =================================
const initialState: TableState<PencairanPinjaman> = { allItems: [], loadingAll: false, error: null };
const pencairanPinjamanSlice = createSlice({
  name: "pencairan_pinjaman",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchPencairanPinjaman.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchPencairanPinjaman.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchPencairanPinjaman.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(processPencairan.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      });
  },
});

export const pencairanPinjamanReducer = pencairanPinjamanSlice.reducer;
