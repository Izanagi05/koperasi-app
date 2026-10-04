import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, Id, TableState, PeranHakAkses } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
// Tabel relasi peran <-> hak akses (PK komposit id_peran + id_hak_akses).
const peranHakAksesService = {
  getAllPeranHakAkses: async (): Promise<ApiResponse<PeranHakAkses[]>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/peran-hak-akses`);
      return response.data;
    } catch (error) {
      console.error("Error fetching peran hak akses:", error);
      throw new Error(errMsg(error));
    }
  },
  grantHakAkses: async (data: PeranHakAkses): Promise<ApiResponse<PeranHakAkses>> => {
    try {
      const response = await apiAuth.post(`${API_URL}/peran-hak-akses`, data);
      return response.data;
    } catch (error) {
      console.error("Error granting hak akses:", error);
      throw new Error(errMsg(error));
    }
  },
  revokeHakAkses: async (idPeran: Id, idHakAkses: Id): Promise<ApiResponse<PeranHakAkses>> => {
    try {
      const response = await apiAuth.delete(`${API_URL}/peran-hak-akses/${idPeran}/${idHakAkses}`);
      return response.data;
    } catch (error) {
      console.error("Error revoking hak akses:", error);
      throw new Error(errMsg(error));
    }
  },
};
export default peranHakAksesService;

// ================================ THUNKS ================================
export const fetchPeranHakAkses = createAsyncThunk("fetchPeranHakAksesThunk", async () => {
  const response = await peranHakAksesService.getAllPeranHakAkses();
  return response.data;
});
export const grantHakAkses = createAsyncThunk("grantHakAksesThunk", async (data: PeranHakAkses) => {
  const response = await peranHakAksesService.grantHakAkses(data);
  return response.data;
});
export const revokeHakAkses = createAsyncThunk(
  "revokeHakAksesThunk",
  async ({ id_peran, id_hak_akses }: PeranHakAkses) => {
    await peranHakAksesService.revokeHakAkses(id_peran, id_hak_akses);
    return { id_peran, id_hak_akses };
  },
);

// ================================ SLICE =================================
const initialState: TableState<PeranHakAkses> = { allItems: [], loadingAll: false, error: null };
const peranHakAksesSlice = createSlice({
  name: "peran_hak_akses",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(fetchPeranHakAkses.pending, (state) => {
        state.loadingAll = true;
      })
      .addCase(fetchPeranHakAkses.fulfilled, (state, action) => {
        state.loadingAll = false;
        state.allItems = action.payload;
      })
      .addCase(fetchPeranHakAkses.rejected, (state, action) => {
        state.loadingAll = false;
        state.error = action.error.message ?? null;
      })
      .addCase(grantHakAkses.fulfilled, (state, action) => {
        state.allItems.push(action.payload);
      })
      .addCase(revokeHakAkses.fulfilled, (state, action) => {
        state.allItems = state.allItems.filter(
          (x) =>
            !(
              x.id_peran === action.payload.id_peran &&
              x.id_hak_akses === action.payload.id_hak_akses
            ),
        );
      });
  },
});

export const peranHakAksesReducer = peranHakAksesSlice.reducer;
