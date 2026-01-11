import request from './request'

export interface NoteModerationDO {
  id: number
  noteId: number
  status: string
  isHandled: boolean
  adminComment: string | null
  createdAt: string
}

export interface HandleModerationRequest {
  action: 'BAN' | 'IGNORE'
  comment: string
}

export interface SensitiveCheckResult {
  noteMeta: {
    noteId: number
    title?: string
  }
  status: string
  sensitiveWords?: string[]
  message?: string
}

export interface BatchCheckRequest {
  noteIds: number[]
  full?: boolean
  concurrency?: number
}

export interface TextCheckRequest {
  text: string
}

/**
 * 获取待审核笔记列表
 */
export const getPendingModerations = (): Promise<NoteModerationDO[]> => {
  return request.get('/v1/admin/sensitive/pending')
}

/**
 * 处理审核结果
 */
export const handleModeration = (id: number, data: HandleModerationRequest): Promise<string> => {
  return request.post(`/v1/admin/sensitive/handle/${id}`, data)
}

/**
 * 检查单个笔记
 */
export const checkNote = (
  noteId: number,
  full?: boolean,
  persist?: boolean
): Promise<SensitiveCheckResult> => {
  return request.post(`/v1/admin/sensitive/check/${noteId}`, null, {
    params: { full, persist }
  })
}

/**
 * 批量检查笔记
 */
export const batchCheckNotes = (
  data: BatchCheckRequest,
  persist?: boolean
): Promise<SensitiveCheckResult[]> => {
  return request.post('/v1/admin/sensitive/check/batch', data, {
    params: { persist }
  })
}

/**
 * 检查文本
 */
export const checkText = (data: TextCheckRequest): Promise<SensitiveCheckResult> => {
  return request.post('/v1/admin/sensitive/check/text', data)
}

