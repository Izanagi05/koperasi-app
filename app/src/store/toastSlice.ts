import { createSlice, type PayloadAction } from "@reduxjs/toolkit";

interface ToastState {
  id: number;
  message: string;
  error: boolean;
}

const initialState: ToastState = { id: 0, message: "", error: false };

const toastSlice = createSlice({
  name: "toast",
  initialState,
  reducers: {
    showToast: (state, action: PayloadAction<{ message: string; error?: boolean }>) => {
      state.id += 1; // agar toast dengan teks sama tetap memulai ulang timer
      state.message = action.payload.message;
      state.error = !!action.payload.error;
    },
    hideToast: (state) => {
      state.message = "";
    },
  },
});

export const { showToast, hideToast } = toastSlice.actions;
export default toastSlice.reducer;
