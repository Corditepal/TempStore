import request from './request'

export interface NoteAdminSummary {
  id: number
  preview: string  // 笔记标题（后端返回的是 preview 字段）
  author: string
  space?: string   // 笔记空间
  notebook?: string // 笔记本
  tag: string
  createdAt?: string
}

export interface NoteListParams {
  author?: string
  tag?: string
  page?: number
  size?: number
}

/**
 * 查询笔记列表（分页）
 */
export const getNoteList = (params: NoteListParams): Promise<NoteAdminSummary[]> => {
  return request.get('/v1/admin/notes', { params })
}

/**
 * 获取笔记详情（通过 ID）
 * 注意：后端可能没有专门的详情接口，这里尝试通过普通笔记接口获取
 */
export const getNoteDetail = (id: number): Promise<any> => {
  // 由于后端没有专门的详情接口，这里返回一个占位符
  // 实际实现可能需要调用其他接口或显示基本信息
  return Promise.resolve({ id })
}

/**
 * 获取文件访问 URL
 */
export interface FileUrlRequest {
  filename: string
}

export const getFileUrl = (data: FileUrlRequest): Promise<string> => {
  return request.post('/v1/noting/notes/files/url', data)
}

/**
 * 删除笔记
 */
export const deleteNote = (id: number): Promise<void> => {
  return request.delete(`/v1/admin/notes/${id}`)
}

