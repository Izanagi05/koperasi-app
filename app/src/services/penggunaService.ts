import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, Pengguna } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const penggunaService = {
  getAllPengguna: async (): Promise<ApiResponse<Pengguna[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pengguna`);
      return response.data;
    } catch (error) {
      console.error("Error fetching pengguna:", error);
      throw new Error(errMsg(error));
    }
  },
  getPengguna: async (id: Id): Promise<ApiResponse<Pengguna>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/pengguna/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting pengguna by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createPengguna: async (data: Payload<Pengguna>): Promise<ApiResponse<Pengguna>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/pengguna`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating pengguna:", error);
      throw new Error(errMsg(error));
    }
  },
  updatePengguna: async (id: Id, data: Payload<Pengguna>): Promise<ApiResponse<Pengguna>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/pengguna/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating pengguna:", error);
      throw new Error(errMsg(error));
    }
  },
  deletePengguna: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/pengguna/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting pengguna:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default penggunaService;

// ================================ THUNKS ================================
export const fetchPengguna = createAsyncThunk("fetchPenggunaThunk", async () => {
  const response = await penggunaService.getAllPengguna();
  return response.data;
});
export const addPengguna = createAsyncThunk("addPenggunaThunk", async (data: Payload<Pengguna>) => {
  const response = await penggunaService.createPengguna(data);
  return response.data;
});
export const updatePengguna = createAsyncThunk("updatePenggunaThunk", async ({ id, data }: { id: Id; data: Payload<Pengguna> }) => {
  const response = await penggunaService.updatePengguna(id, data);
  return response.data;
});
export const deletePengguna = createAsyncThunk("deletePenggunaThunk", async (id: Id) => {
  await penggunaService.deletePengguna(id);
  return id;
});

// ================================ SLICE =================================
const initialState: TableState<Pengguna> = { allItems: [], loadingAll: false, error: null };
const penggunaSlice = createSlice({
  name: "pengguna",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchPengguna.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchPengguna.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchPengguna.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addPengguna.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updatePengguna.fulfilled, (state, action) => {
        const index = state.allItems.findIndex((t) => t.id_pengguna === action.payload.id_pengguna);
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deletePengguna.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_pengguna !== action.payload);
      });
  },
});

export const penggunaReducer = penggunaSlice.reducer;
