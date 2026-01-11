import request from './request'

export interface CommentAdminVO {
  id: number
  content: string
  username: string
  note: string
  parentId: number | null
  likes: number
  replies: number
  createdAt: string
}

export interface CommentListParams {
  date?: string // YYYY-MM-DD
  publisher?: string
  page?: number
  size?: number
}

/**
 * 查询评论列表（分页）
 */
export const getCommentList = (params: CommentListParams): Promise<CommentAdminVO[]> => {
  return request.get('/v1/admin/comments', { params })
}

/**
 * 删除评论
 */
export const deleteComment = (id: number): Promise<void> => {
  return request.delete(`/v1/admin/comments/${id}`)
}

