import request from './request'

export interface UserAdminVO {
  id: number
  username: string
  studentId: string
  email: string
  createdAt: string
}

export interface UserUpdateRequest {
  username?: string
  email?: string
  studentNumber?: string
}

/**
 * 查询用户列表
 */
export const getUserList = (studentId?: string): Promise<UserAdminVO[]> => {
  return request.get('/v1/admin/users', {
    params: { studentId }
  })
}

/**
 * 更新用户信息
 */
export const updateUser = (id: number, data: UserUpdateRequest): Promise<UserAdminVO> => {
  return request.put(`/v1/admin/users/${id}`, data)
}

/**
 * 删除用户
 */
export const deleteUser = (id: number): Promise<void> => {
  return request.delete(`/v1/admin/users/${id}`)
}

