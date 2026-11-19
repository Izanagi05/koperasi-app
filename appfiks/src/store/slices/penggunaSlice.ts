import { createAsyncThunk, createSlice } from "@reduxjs/toolkit";
import type { ManagedPengguna } from "../../types/cooperative-extra";
import type { PenggunaRole } from "../../types";
import {
  penggunaApi,
  type CreatePenggunaPayload,
  type UpdatePenggunaPayload,
} from "../../services/api/usersApi";

type PenggunaState = {
  items: ManagedPengguna[];
  loading: boolean;
  error: string | null;
};

const initialState: PenggunaState = {
  items: [],
  loading: false,
  error: null,
};

interface PenggunaThunkConfig {
  rejectValue: string;
}

function errorMessage(error: unknown): string {
  if (error instanceof Error) return error.message;
  if (typeof error === "string") return error;
  return "Terjadi kesalahan pada modul pengguna.";
}

export const fetchManagedPengguna = createAsyncThunk<
  ManagedPengguna[],
  void,
  PenggunaThunkConfig
>("pengguna/fetchAll", async (_, { rejectWithValue }) => {
  try {
    return await penggunaApi.list();
  } catch (error) {
    return rejectWithValue(errorMessage(error));
  }
});

export const createManagedPengguna = createAsyncThunk<
  ManagedPengguna,
  CreatePenggunaPayload,
  PenggunaThunkConfig
>("pengguna/create", async (payload, { rejectWithValue }) => {
  try {
    return await penggunaApi.create(payload);
  } catch (error) {
    return rejectWithValue(errorMessage(error));
  }
});

export const updateManagedPengguna = createAsyncThunk<
  ManagedPengguna,
  { id: string | number; data: UpdatePenggunaPayload },
  PenggunaThunkConfig
>("pengguna/update", async ({ id, data }, { rejectWithValue }) => {
  try {
    return await penggunaApi.update(id, data);
  } catch (error) {
    return rejectWithValue(errorMessage(error));
  }
});

export const setManagedPenggunaActive = createAsyncThunk<
  ManagedPengguna,
  { id: string | number; isActive: boolean },
  PenggunaThunkConfig
>("pengguna/setActive", async ({ id, isActive }, { rejectWithValue }) => {
  try {
    return await penggunaApi.setActive(id, isActive);
  } catch (error) {
    return rejectWithValue(errorMessage(error));
  }
});

export const setManagedPenggunaRole = createAsyncThunk<
  ManagedPengguna,
  { id: string | number; role: PenggunaRole | string },
  PenggunaThunkConfig
>("pengguna/setRole", async ({ id, role }, { rejectWithValue }) => {
  try {
    return await penggunaApi.setRole(id, role);
  } catch (error) {
    return rejectWithValue(errorMessage(error));
  }
});

export const deleteManagedPengguna = createAsyncThunk<
  string,
  string | number,
  PenggunaThunkConfig
>("pengguna/delete", async (id, { rejectWithValue }) => {
  try {
    const res = await penggunaApi.delete(id);
    return String(res?.id ?? id);
  } catch (error) {
    return rejectWithValue(errorMessage(error));
  }
});

const penggunaSlice = createSlice({
  name: "pengguna",
  initialState,
  reducers: {},
  extraReducers: (builder) => {
    builder
      // Fetch
      .addCase(fetchManagedPengguna.pending, (state) => {
        state.loading = true;
        state.error = null;
      })
      .addCase(fetchManagedPengguna.fulfilled, (state, action) => {
        state.loading = false;
        const payload = action.payload as any;
        if (Array.isArray(payload)) {
          state.items = payload;
        } else if (Array.isArray(payload?.data)) {
          state.items = payload.data;
        } else if (Array.isArray(payload?.data?.data)) {
          state.items = payload.data.data;
        } else {
          state.items = [];
        }
      })
      .addCase(fetchManagedPengguna.rejected, (state, action) => {
        state.loading = false;
        state.error = action.payload ?? action.error.message ?? "Gagal memuat pengguna.";
      })
      // Create
      .addCase(createManagedPengguna.fulfilled, (state, action) => {
        if (!Array.isArray(state.items)) state.items = [];
        state.items.unshift(action.payload);
      })
      // Update
      .addCase(updateManagedPengguna.fulfilled, (state, action) => {
        const index = state.items.findIndex((pengguna) => String(pengguna.id) === String(action.payload.id));
        if (index !== -1) {
          state.items[index] = { ...state.items[index], ...action.payload };
        }
      })
      // Set Active
      .addCase(setManagedPenggunaActive.fulfilled, (state, action) => {
        const index = state.items.findIndex((pengguna) => String(pengguna.id) === String(action.payload.id));
        if (index !== -1) {
          state.items[index] = { ...state.items[index], ...action.payload };
        }
      })
      // Set Role
      .addCase(setManagedPenggunaRole.fulfilled, (state, action) => {
        const index = state.items.findIndex((pengguna) => String(pengguna.id) === String(action.payload.id));
        if (index !== -1) {
          state.items[index] = { ...state.items[index], ...action.payload };
        }
      })
      .addCase(setManagedPenggunaRole.rejected, (state, action) => {
        state.error =
          action.payload ?? action.error.message ?? "Gagal memperbarui peran pengguna.";
      })
      // Delete
      .addCase(deleteManagedPengguna.fulfilled, (state, action) => {
        const deletedId = String(action.payload);
        if (!Array.isArray(state.items)) state.items = [];
        state.items = state.items.filter((u) => String(u.id) !== deletedId);
      });
  },
});

export default penggunaSlice.reducer;
