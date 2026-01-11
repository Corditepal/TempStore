import request from './request'

export interface LoginRequest {
  email?: string
  studentNumber?: string
  password: string
}

export interface LoginResponse {
  token: string
}

export interface UserInfo {
  id: number
  username: string
  email: string
  studentNumber: string
  enabled: boolean
  isAdmin?: boolean
}

/**
 * 管理员登录
 */
export const login = (data: LoginRequest): Promise<LoginResponse> => {
  return request.post('/v1/auth/login', data)
}

/**
 * 获取当前用户信息
 */
export const getCurrentUser = (): Promise<UserInfo> => {
  return request.get('/v1/auth/me')
}

