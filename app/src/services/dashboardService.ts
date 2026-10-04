import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, DashboardState, DashboardSummary } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const dashboardService = {
  getDashboardSummary: async (): Promise<ApiResponse<DashboardSummary>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/dashboard/summary`);
      return response.data;
    } catch (error) {
      console.error("Error fetching dashboard summary:", error);
      throw new Error(errMsg(error));
    }
  },
};

// ================================ THUNKS ================================
export const fetchDashboardSummary = createAsyncThunk("fetchDashboardSummaryThunk", async () => {
  const response = await dashboardService.getDashboardSummary();
  return response.data;
});

// ================================ SLICE =================================
const initialState: DashboardState = { summary: null, loading: false, error: null };
const dashboardSlice = createSlice({
  name: "dashboard",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchDashboardSummary.pending, (state) => {
        state.loading = true;
      })
      .addCase(fetchDashboardSummary.fulfilled, (state, action) => {
        state.loading = false;
        state.summary = action.payload;
      })
      .addCase(fetchDashboardSummary.rejected, (state, action) => {
        state.loading = false;
        state.error = action.error.message ?? null;
      });
  },
});

export default dashboardSlice.reducer;
