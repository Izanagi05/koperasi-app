import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, Payload, TableState, LogAudit } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const logAuditService = {
  getAllLogAudit: async (): Promise<ApiResponse<LogAudit[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/log-audit`);
      return response.data;
    } catch (error) {
      console.error("Error fetching log audit:", error);
      throw new Error(errMsg(error));
    }
  },
  getLogAudit: async (id: Id): Promise<ApiResponse<LogAudit>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/log-audit/${id}`);
      return response.data;
    } catch (error) {
      console.error("Error getting log audit by ID:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default logAuditService;

// ================================ THUNKS ================================
export const fetchLogAudit = createAsyncThunk("fetchLogAuditThunk", async () => {
  const response = await logAuditService.getAllLogAudit();
  return response.data;
});

// ================================ SLICE =================================
const initialState: TableState<LogAudit> = { allItems: [], loadingAll: false, error: null };
const logAuditSlice = createSlice({
  name: "log_audit",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchLogAudit.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchLogAudit.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchLogAudit.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      });
  },
});

export const logAuditReducer = logAuditSlice.reducer;
