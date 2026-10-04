import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, Peran } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const peranService = {
  getAllPeran: async (): Promise<ApiResponse<Peran[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/peran`);
      return response.data;
    } catch (error) {
      console.error("Error fetching peran:", error);
      throw new Error(errMsg(error));
    }
  },
  getPeran: async (id: Id): Promise<ApiResponse<Peran>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/peran/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting peran by ID:", error);
      throw new Error(errMsg(error));
    }
  },
  createPeran: async (data: Payload<Peran>): Promise<ApiResponse<Peran>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/peran`, data);
      return response.data;
    } catch (error) {
      console.error("Error creating peran:", error);
      throw new Error(errMsg(error));
    }
  },
  updatePeran: async (id: Id, data: Payload<Peran>): Promise<ApiResponse<Peran>> => {
    try {
      const response = await apiAuth.put(`${API_URL}/peran/${id}`, data);
      return response.data;
    } catch (error) {
      console.error("Error updating peran:", error);
      throw new Error(errMsg(error));
    }
  },
  deletePeran: async (id: Id): Promise<ApiResponse<Record<string, Id>>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/peran/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error deleting peran:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default peranService;

// ================================ THUNKS ================================
export const fetchPeran = createAsyncThunk("fetchPeranThunk", async () => {
  const response = await peranService.getAllPeran();
  return response.data;
});
export const addPeran = createAsyncThunk("addPeranThunk", async (data: Payload<Peran>) => {
  const response = await peranService.createPeran(data);
  return response.data;
});
export const updatePeran = createAsyncThunk("updatePeranThunk", async ({ id, data }: { id: Id; data: Payload<Peran> }) => {
  const response = await peranService.updatePeran(id, data);
  return response.data;
});
export const deletePeran = createAsyncThunk("deletePeranThunk", async (id: Id) => {
  await peranService.deletePeran(id);
  return id;
});

// ================================ SLICE =================================
const initialState: TableState<Peran> = { allItems: [], loadingAll: false, error: null };
const peranSlice = createSlice({
  name: "peran",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchPeran.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchPeran.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchPeran.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(addPeran.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(updatePeran.fulfilled, (state, action) => {
        const index = state.allItems.findIndex((t) => t.id_peran === action.payload.id_peran);
        if (index !== -1) state.allItems[index] = action.payload;
      })
      .addCase(deletePeran.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter((t) => t.id_peran !== action.payload);
      });
  },
});

export const peranReducer = peranSlice.reducer;
