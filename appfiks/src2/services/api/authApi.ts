import type { User, UserRole } from '../../types'
import { apiRequest, setApiAccessToken } from './client'

export interface LoginCredentials {
  usernameOrEmail: string
  password: string
}

export interface AuthSession {
  accessToken: string
  user: User
  role: UserRole
}

export const authApi = {
  async login(credentials: LoginCredentials): Promise<AuthSession> {
    const session = await apiRequest<AuthSession>('/auth/login', { method: 'POST', body: credentials })
    setApiAccessToken(session.accessToken)
    return session
  },
  async me(): Promise<AuthSession['user']> {
    return apiRequest<AuthSession['user']>('/auth/me')
  },
  async logout(): Promise<void> {
    try {
      await apiRequest<void>('/auth/logout', { method: 'POST' })
    } finally {
      setApiAccessToken(null)
    }
  },
}
