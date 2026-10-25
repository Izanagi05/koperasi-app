import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import type { User } from '@/types'
import { INITIAL_USERS } from '@/data/mockData'
import { authActions } from '@/store/slices/authSlice'
import { store } from '@/store'
import { setApiAccessToken } from '@/services/api/client'

type AuthState = {
  user: User | null
  setUser: (user: User | null, accessToken?: string | null) => void
  logout: () => void
}

const STORAGE_KEY = 'berkahbersama.auth.session'
const TOKEN_STORAGE_KEY = 'berkahbersama.auth.token'
const AuthContext = createContext<AuthState | null>(null)

function resolveMembershipRole(user: User): User {
  const member = store.getState().cooperative.members.find((item) => item.id === user.memberId || item.userId === user.id)
  if (!member) return user
  if (member.status === 'ACTIVE' && user.role === 'calon_anggota') return { ...user, role: 'anggota', memberId: member.id }
  if (user.role === 'anggota' && !user.memberId) return { ...user, memberId: member.id }
  return user
}

function restoreSession(): User | null {
  if (typeof window === 'undefined') return null
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY)
    const token = window.localStorage.getItem(TOKEN_STORAGE_KEY)
    setApiAccessToken(token)
    if (!raw) return null
    const candidate = JSON.parse(raw) as User
    const validRoles = Object.keys(INITIAL_USERS)
    if (!candidate || typeof candidate.id !== 'string' || !validRoles.includes(candidate.role)) return null
    return resolveMembershipRole(candidate)
  } catch {
    return null
  }
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUserState] = useState<User | null>(restoreSession)

  const setUser = (userInput: User | null, accessToken: string | null = null) => {
    const nextUser = userInput ? resolveMembershipRole(userInput) : null
    setUserState(nextUser)
    setApiAccessToken(nextUser ? accessToken : null)
    if (typeof window !== 'undefined') {
      if (nextUser && accessToken) window.localStorage.setItem(TOKEN_STORAGE_KEY, accessToken)
      else window.localStorage.removeItem(TOKEN_STORAGE_KEY)
    }
    if (typeof window !== 'undefined') {
      if (nextUser) window.localStorage.setItem(STORAGE_KEY, JSON.stringify(nextUser))
      else window.localStorage.removeItem(STORAGE_KEY)
    }
    if (nextUser) {
      store.dispatch(authActions.setCurrentUser({ user: nextUser, role: nextUser.role }))
    } else {
      store.dispatch(authActions.signOutToMemberPreview())
    }
  }

  useEffect(() => {
    if (user) store.dispatch(authActions.setCurrentUser({ user, role: user.role }))
  }, [user])

  const logout = () => setUser(null)
  const value = useMemo(() => ({ user, setUser, logout }), [user])
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

export function useAuth(): AuthState {
  const ctx = useContext(AuthContext)
  if (!ctx) throw new Error('useAuth harus dipakai di dalam <AuthProvider>')
  return ctx
}
