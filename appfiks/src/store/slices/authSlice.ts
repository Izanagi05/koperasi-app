import { createSlice, type PayloadAction } from '@reduxjs/toolkit'
import type { User, UserRole } from '../../types'
import { INITIAL_USERS } from '../../data/mockData'

export interface AuthState {
  currentRole: UserRole
  currentUser: User
}

const initialState: AuthState = {
  currentRole: 'anggota',
  currentUser: INITIAL_USERS.anggota,
}

const authSlice = createSlice({
  name: 'auth',
  initialState,
  reducers: {
    switchRole(state, action: PayloadAction<UserRole>) {
      state.currentRole = action.payload
      state.currentUser = INITIAL_USERS[action.payload]
    },
    setCurrentUser(state, action: PayloadAction<{ user: User; role: UserRole }>) {
      state.currentUser = action.payload.user
      state.currentRole = action.payload.role
    },
    signOutToMemberPreview(state) {
      state.currentRole = 'anggota'
      state.currentUser = INITIAL_USERS.anggota
    },
  },
})

export const authActions = authSlice.actions
export default authSlice.reducer
