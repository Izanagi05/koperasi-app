import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, PembayaranPinjaman } from "@/types";
import angsuranPinjamanService from "./angsuranPinjamanService";
import pinjamanService from "./pinjamanService";
import { postFinance } from "./transaksiKeuanganService";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const pembayaranPinjamanService = {
  getAllPembayaranPinjaman: async (): Promise<ApiResponse<PembayaranPinjaman[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pembayaran-pinjaman`);
      return response.data;
    } catch (error) {
      console.error("Error fetching pembayaran pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  getPembayaranPinjaman: async (id: Id): Promise<ApiResponse<PembayaranPinjaman>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pembayaran-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting pembayaran pinjaman by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createPembayaranPinjaman: async (data: Payload<PembayaranPinjaman>): Promise<ApiResponse<PembayaranPinjaman>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/pembayaran-pinjaman`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating pembayaran pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  updatePembayaranPinjaman: async (id: Id, data: Payload<PembayaranPinjaman>): Promise<ApiResponse<PembayaranPinjaman>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/pembayaran-pinjaman/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating pembayaran pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  deletePembayaranPinjaman: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/pembayaran-pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting pembayaran pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default pembayaranPinjamanService;

/** Efek samping pembayaran: update angsuran, sisa pinjaman, dan jurnal keuangan. */
const applyPayment = async (rec: PembayaranPinjaman) => {
  const angsuran = (await angsuranPinjamanService.getAngsuranPinjaman(rec.id_angsuran)).data;
  const dibayar = Number(angsuran.jumlah_dibayar) + Number(rec.nominal);
  const sisa = Math.max(0, Number(angsuran.total_tagihan) - dibayar);
  await angsuranPinjamanService.updateAngsuranPinjaman(angsuran.id_angsuran, {
    jumlah_dibayar: dibayar,
    sisa_tagihan: sisa,
    status: sisa === 0 ? "Lunas" : "Sebagian",
  });

  const pinjaman = (await pinjamanService.getPinjaman(rec.id_pinjaman)).data;
  const sisaPinjaman = Math.max(0, Number(pinjaman.sisa_pinjaman) - Number(rec.nominal));
  await pinjamanService.updatePinjaman(pinjaman.id_pinjaman, {
    sisa_pinjaman: sisaPinjaman,
    ...(sisaPinjaman === 0 ? { status: "Lunas", dilunasi_pada: new Date().toISOString() } : {}),
  });

  await postFinance({
    kode: "PJM-ANG",
    nominal: Number(rec.nominal),
    deskripsi: `Pembayaran ${rec.nomor_kwitansi}`,
    jenis_referensi: "pembayaran_pinjaman",
    id_referensi: rec.id_pembayaran_pinjaman,
    userId: rec.dicatat_oleh,
  });
};

// ================================ THUNKS ================================
export const fetchPembayaranPinjaman = createAsyncThunk(
  "fetchPembayaranPinjamanThunk",
  async () => {
    const response = await pembayaranPinjamanService.getAllPembayaranPinjaman();
    return response.data;
  },
);
export const addPembayaranPinjaman = createAsyncThunk(
  "addPembayaranPinjamanThunk",
  async (data: Payload<PembayaranPinjaman>) => {
    const response = await pembayaranPinjamanService.createPembayaranPinjaman(data);
    const rec = response.data;
    if (rec.status === "Selesai") await applyPayment(rec);
    return rec;
  },
);
export const updatePembayaranPinjaman = createAsyncThunk(
  "updatePembayaranPinjamanThunk",
  async ({ id, data }: { id: Id; data: Payload<PembayaranPinjaman> }) => {
    const response = await pembayaranPinjamanService.updatePembayaranPinjaman(id, data);
    return response.data;
  },
);
export const deletePembayaranPinjaman = createAsyncThunk(
  "deletePembayaranPinjamanThunk",
  async (id: Id) => {
    await pembayaranPinjamanService.deletePembayaranPinjaman(id);
    return id;
  },
);

// ================================ SLICE =================================
const initialState: TableState<PembayaranPinjaman> = { allItems: [], loadingAll: false, error: null };
const pembayaranPinjamanSlice = createSlice({
  name: "pembayaran_pinjaman",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchPembayaranPinjaman.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchPembayaranPinjaman.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchPembayaranPinjaman.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addPembayaranPinjaman.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updatePembayaranPinjaman.fulfilled, (state, action) => {
        const index = state.allItems.findIndex(
          (t) => t.id_pembayaran_pinjaman === action.payload.id_pembayaran_pinjaman,
        );
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deletePembayaranPinjaman.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_pembayaran_pinjaman !== action.payload);
      });
  },
});

export const pembayaranPinjamanReducer = pembayaranPinjamanSlice.reducer;
