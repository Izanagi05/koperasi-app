import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, Pinjaman } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const pinjamanService = {
  getAllPinjaman: async (): Promise<ApiResponse<Pinjaman[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pinjaman`);
      return response.data;
    } catch (error) {
      console.error("Error fetching pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  getPinjaman: async (id: Id): Promise<ApiResponse<Pinjaman>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting pinjaman by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createPinjaman: async (data: Payload<Pinjaman>): Promise<ApiResponse<Pinjaman>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/pinjaman`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  updatePinjaman: async (id: Id, data: Payload<Pinjaman>): Promise<ApiResponse<Pinjaman>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/pinjaman/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
  deletePinjaman: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/pinjaman/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting pinjaman:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default pinjamanService;

// ================================ THUNKS ================================
export const fetchPinjaman = createAsyncThunk("fetchPinjamanThunk", async () => {
  const response = await pinjamanService.getAllPinjaman();
  return response.data;
});
export const addPinjaman = createAsyncThunk("addPinjamanThunk", async (data: Payload<Pinjaman>) => {
  const response = await pinjamanService.createPinjaman(data);
  return response.data;
});
export const updatePinjaman = createAsyncThunk("updatePinjamanThunk", async ({ id, data }: { id: Id; data: Payload<Pinjaman> }) => {
  const response = await pinjamanService.updatePinjaman(id, data);
  return response.data;
});
export const deletePinjaman = createAsyncThunk("deletePinjamanThunk", async (id: Id) => {
  await pinjamanService.deletePinjaman(id);
  return id;
});

// ================================ SLICE =================================
const initialState: TableState<Pinjaman> = { allItems: [], loadingAll: false, error: null };
const pinjamanSlice = createSlice({
  name: "pinjaman",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchPinjaman.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchPinjaman.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchPinjaman.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addPinjaman.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updatePinjaman.fulfilled, (state, action) => {
        const index = state.allItems.findIndex((t) => t.id_pinjaman === action.payload.id_pinjaman);
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deletePinjaman.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_pinjaman !== action.payload);
      });
  },
});

export const pinjamanReducer = pinjamanSlice.reducer;
