import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, HakAkses } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const hakAksesService = {
  getAllHakAkses: async (): Promise<ApiResponse<HakAkses[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/hak-akses`);
      return response.data;
    } catch (error) {
      console.error("Error fetching hak akses:", error);
      throw new Error(errMsg(error));
    }
  },
  getHakAkses: async (id: Id): Promise<ApiResponse<HakAkses>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/hak-akses/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting hak akses by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createHakAkses: async (data: Payload<HakAkses>): Promise<ApiResponse<HakAkses>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/hak-akses`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating hak akses:", error);
      throw new Error(errMsg(error));
    }
  },
  updateHakAkses: async (id: Id, data: Payload<HakAkses>): Promise<ApiResponse<HakAkses>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/hak-akses/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating hak akses:", error);
      throw new Error(errMsg(error));
    }
  },
  deleteHakAkses: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/hak-akses/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting hak akses:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default hakAksesService;

// ================================ THUNKS ================================
export const fetchHakAkses = createAsyncThunk("fetchHakAksesThunk", async () => {
  const response = await hakAksesService.getAllHakAkses();
  return response.data;
});
export const addHakAkses = createAsyncThunk("addHakAksesThunk", async (data: Payload<HakAkses>) => {
  const response = await hakAksesService.createHakAkses(data);
  return response.data;
});
export const updateHakAkses = createAsyncThunk("updateHakAksesThunk", async ({ id, data }: { id: Id; data: Payload<HakAkses> }) => {
  const response = await hakAksesService.updateHakAkses(id, data);
  return response.data;
});
export const deleteHakAkses = createAsyncThunk("deleteHakAksesThunk", async (id: Id) => {
  await hakAksesService.deleteHakAkses(id);
  return id;
});

// ================================ SLICE =================================
const initialState: TableState<HakAkses> = { allItems: [], loadingAll: false, error: null };
const hakAksesSlice = createSlice({
  name: "hak_akses",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchHakAkses.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchHakAkses.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchHakAkses.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addHakAkses.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updateHakAkses.fulfilled, (state, action) => {
        const index = state.allItems.findIndex(
          (t) => t.id_hak_akses === action.payload.id_hak_akses,
        );
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deleteHakAkses.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_hak_akses !== action.payload);
      });
  },
});

export const hakAksesReducer = hakAksesSlice.reducer;
