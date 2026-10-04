import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, TransaksiKas } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const transaksiKasService = {
  getAllTransaksiKas: async (): Promise<ApiResponse<TransaksiKas[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/transaksi-kas`);
      return response.data;
    } catch (error) {
      console.error("Error fetching transaksi kas:", error);
      throw new Error(errMsg(error));
    }
  },
  getTransaksiKas: async (id: Id): Promise<ApiResponse<TransaksiKas>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/transaksi-kas/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting transaksi kas by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createTransaksiKas: async (data: Payload<TransaksiKas>): Promise<ApiResponse<TransaksiKas>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/transaksi-kas`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating transaksi kas:", error);
      throw new Error(errMsg(error));
    }
  },
  updateTransaksiKas: async (id: Id, data: Payload<TransaksiKas>): Promise<ApiResponse<TransaksiKas>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/transaksi-kas/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating transaksi kas:", error);
      throw new Error(errMsg(error));
    }
  },
  deleteTransaksiKas: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/transaksi-kas/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting transaksi kas:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default transaksiKasService;

// ================================ THUNKS ================================
export const fetchTransaksiKas = createAsyncThunk("fetchTransaksiKasThunk", async () => {
  const response = await transaksiKasService.getAllTransaksiKas();
  return response.data;
});
export const addTransaksiKas = createAsyncThunk("addTransaksiKasThunk", async (data: Payload<TransaksiKas>) => {
  const response = await transaksiKasService.createTransaksiKas(data);
  return response.data;
});
export const updateTransaksiKas = createAsyncThunk(
  "updateTransaksiKasThunk",
  async ({ id, data }: { id: Id; data: Payload<TransaksiKas> }) => {
    const response = await transaksiKasService.updateTransaksiKas(id, data);
    return response.data;
  },
);
export const deleteTransaksiKas = createAsyncThunk("deleteTransaksiKasThunk", async (id: Id) => {
  await transaksiKasService.deleteTransaksiKas(id);
  return id;
});

// ================================ SLICE =================================
const initialState: TableState<TransaksiKas> = { allItems: [], loadingAll: false, error: null };
const transaksiKasSlice = createSlice({
  name: "transaksi_kas",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchTransaksiKas.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchTransaksiKas.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchTransaksiKas.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addTransaksiKas.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updateTransaksiKas.fulfilled, (state, action) => {
        const index = state.allItems.findIndex(
          (t) => t.id_transaksi_kas === action.payload.id_transaksi_kas,
        );
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deleteTransaksiKas.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_transaksi_kas !== action.payload);
      });
  },
});

export const transaksiKasReducer = transaksiKasSlice.reducer;
