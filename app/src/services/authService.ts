import { createSlice, createAsyncThunk } from "@reduxjs/toolkit";
import axios from "axios";
import apiAuth, { errMsg } from "./api";
import type { ApiResponse, AuthPayload, AuthState } from "@/types";

const API_URL = import.meta.env.VITE_API_URL;

// =============================== SERVICE ===============================
const authService = {
  login: async (identitas: string, sandi: string): Promise<ApiResponse<AuthPayload>> => {
    try {
      const response = await axios.post(`${API_URL}/auth/login`, { identitas, sandi });
      return response.data;
    } catch (error) {
      console.error("Error login:", error);
      throw new Error(errMsg(error));
    }
  },
  me: async (): Promise<ApiResponse<Omit<AuthPayload, "token">>> => {
    try {
      const response = await apiAuth.get(`${API_URL}/auth/me`);
      return response.data;
    } catch (error) {
      console.error("Error fetching current user:", error);
      throw new Error(errMsg(error));
    }
  },
};

// ================================ THUNKS ================================
export const loginUser = createAsyncThunk("loginUserThunk", async ({ identitas, sandi }: { identitas: string; sandi: string }) => {
  const response = await authService.login(identitas, sandi);
  localStorage.setItem("token", response.data.token);
  return response.data; // { token, user, permissions }
});

/** Dipanggil saat aplikasi dibuka: memulihkan sesi dari token yang tersimpan. */
export const fetchMe = createAsyncThunk("fetchMeThunk", async () => {
  try {
    const response = await authService.me();
    return response.data; // { user, permissions }
  } catch (error) {
    localStorage.removeItem("token"); // token tidak valid
    throw error;
  }
});

export const logoutUser = createAsyncThunk("logoutUserThunk", async () => {
  localStorage.removeItem("token");
});

// ================================ SLICE =================================
// initialState berupa fungsi agar state benar-benar bersih saat di-reset ketika logout.
const authSlice = createSlice({
  name: "auth",
  initialState: (): AuthState => {
    const token = localStorage.getItem("token");
    return {
      token,
      user: null,
      permissions: [],
      loading: false, // proses login
      checking: !!token, // sedang memulihkan sesi
      error: null,
    };
  },
  reducers: {},
  extraReducers: (builder) => {
    builder
      .addCase(loginUser.pending, (state) => {
        state.loading = true;
        state.error = null;
      })
      .addCase(loginUser.fulfilled, (state, action) => {
        state.loading = false;
        state.token = action.payload.token;
        state.user = action.payload.user;
        state.permissions = action.payload.permissions;
      })
      .addCase(loginUser.rejected, (state, action) => {
        state.loading = false;
        state.error = action.error.message ?? null;
      })
      .addCase(fetchMe.pending, (state) => {
        state.checking = true;
      })
      .addCase(fetchMe.fulfilled, (state, action) => {
        state.checking = false;
        state.user = action.payload.user;
        state.permissions = action.payload.permissions;
      })
      .addCase(fetchMe.rejected, (state) => {
        state.checking = false;
        state.token = null;
      });
  },
});

export default authSlice.reducer;
