import { configureStore, combineReducers, type UnknownAction } from "@reduxjs/toolkit"
import { reducers } from "@/services";
import auth, { logoutUser } from "@/services/authService";
import dashboard from "@/services/dashboardService";
import toast from "./toastSlice";

const appReducer = combineReducers({ auth, dashboard, toast, ...reducers });

// Saat logout seluruh state dibersihkan, supaya data pengguna sebelumnya tidak tersisa.
const rootReducer = (state: ReturnType<typeof appReducer> | undefined, action: UnknownAction) =>
  appReducer(action.type === logoutUser.fulfilled.type ? undefined : state, action);

export const store = configureStore({ reducer: rootReducer });

export type RootState = ReturnType<typeof appReducer>;
export type AppDispatch = typeof store.dispatch;
