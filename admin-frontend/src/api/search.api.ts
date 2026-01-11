import request from './request'

export interface NoteSearchVO {
  id: number
  title: string
  contentSummary: string
  authorName: string
  tags: string[]
  viewCount: number
  likeCount: number
  score?: number
}

export interface SearchRequest {
  keyword: string
}

/**
 * 搜索笔记（管理员端）
 */
export const searchNotes = (data: SearchRequest): Promise<NoteSearchVO[]> => {
  return request.post('/v1/admin/search/notes', data)
}

