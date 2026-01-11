import axios, { AxiosInstance, AxiosRequestConfig, AxiosResponse } from 'axios'
import { ElMessage } from 'element-plus'
import { useAuthStore } from '@/stores/auth.store'

// 响应数据格式
interface ApiResponse<T = any> {
  code: number
  message: string
  data: T
}

const request: AxiosInstance = axios.create({
  baseURL: '/api',
  timeout: 10000,
  headers: {
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json; charset=utf-8'
  },
  // Safari 需要明确指定响应类型
  responseType: 'json',
  // 确保使用 UTF-8 编码
  transformResponse: [
    function (data) {
      // 如果是字符串，确保正确解析为 UTF-8
      if (typeof data === 'string') {
        try {
          return JSON.parse(data)
        } catch (e) {
          return data
        }
      }
      return data
    }
  ]
})

// 请求拦截器
request.interceptors.request.use(
  (config: AxiosRequestConfig) => {
    const authStore = useAuthStore()
    if (authStore.token && config.headers) {
      config.headers.Authorization = `Bearer ${authStore.token}`
    }
    
    // 调试日志（仅用于登录请求）
    if (config.url?.includes('/login') && config.data) {
      console.log('请求拦截器 - 登录请求:', {
        url: config.url,
        method: config.method,
        data: typeof config.data === 'string' ? config.data : JSON.stringify(config.data),
        headers: config.headers
      })
    }
    
    return config
  },
  (error) => {
    return Promise.reject(error)
  }
)

/**
 * 修复后端返回的乱码
 * 问题：后端从 Elasticsearch 读取数据时，UTF-8 字节序列被错误解析为 latin1
 * 解决：将字符串重新编码为 latin1 字节序列，然后解码为 UTF-8
 */
function fixEncoding(text: string): string {
  if (!text || typeof text !== 'string') return text
  
  // 检查是否包含乱码特征字符或控制字符
  const hasGarbled = text.includes('ç') || text.includes('å') || text.includes('ä') || 
                     text.includes('„') || text.includes('\u001e') || text.includes('\u0014')
  
  if (!hasGarbled) {
    return text
  }
  
  try {
    // 方法1：使用 TextEncoder/TextDecoder
    // 将字符串按 latin1 编码为字节，然后按 UTF-8 解码
    const encoder = new TextEncoder()
    const decoder = new TextDecoder('utf-8')
    
    // 先尝试：将每个字符的 charCode 转换为字节
    const bytes: number[] = []
    for (let i = 0; i < text.length; i++) {
      const code = text.charCodeAt(i)
      if (code <= 255) {
        bytes.push(code)
      } else {
        // 对于超出范围的字符，提取低 8 位
        bytes.push(code & 0xFF)
      }
    }
    
    // 使用 TextDecoder 解码
    let fixed = decoder.decode(new Uint8Array(bytes))
    
    // 验证：如果修复后还有乱码，尝试另一种方法
    if (fixed.includes('ç') || fixed.includes('å') || fixed.includes('ä')) {
      // 方法2：直接使用 latin1 编码
      try {
        const latin1Bytes = new Uint8Array(text.length)
        for (let i = 0; i < text.length; i++) {
          latin1Bytes[i] = text.charCodeAt(i) & 0xFF
        }
        fixed = new TextDecoder('utf-8', { fatal: false }).decode(latin1Bytes)
      } catch (e) {
        console.warn('方法2修复失败:', e)
      }
    }
    
    return fixed
  } catch (e) {
    console.warn('编码修复失败:', e, '原始文本:', text.substring(0, 50))
    return text
  }
}

// 响应拦截器
request.interceptors.response.use(
  (response: AxiosResponse<ApiResponse | any>) => {
    // 详细日志：记录响应基本信息
    const isSearchRequest = response.config.url?.includes('/search/notes')
    
    if (isSearchRequest) {
      console.group('🔍 响应拦截器 - 搜索接口详细日志')
      console.log('📡 请求信息:', {
        url: response.config.url,
        method: response.config.method,
        status: response.status,
        statusText: response.statusText
      })
      
      console.log('📋 响应头信息:', {
        'content-type': response.headers['content-type'] || response.headers['Content-Type'],
        'content-encoding': response.headers['content-encoding'] || response.headers['Content-Encoding'],
        'content-length': response.headers['content-length'] || response.headers['Content-Length'],
        'charset': (response.headers['content-type'] || response.headers['Content-Type'] || '').match(/charset=([^;]+)/)?.[1]
      })
    }
    
    // Safari 编码修复：确保响应数据正确解码
    let res = response.data
    
    // 详细日志：记录原始响应数据类型
    if (isSearchRequest) {
      console.log('📦 原始响应数据类型:', {
        type: typeof res,
        isString: typeof res === 'string',
        isObject: typeof res === 'object',
        preview: typeof res === 'string' 
          ? res.substring(0, 200) 
          : JSON.stringify(res).substring(0, 200)
      })
    }
    
    // 如果是字符串响应（Safari 有时会返回字符串），需要解析
    if (typeof res === 'string') {
      try {
        const parsed = JSON.parse(res)
        if (isSearchRequest) {
          console.log('✅ 字符串响应解析成功')
        }
        res = parsed
      } catch (e) {
        if (isSearchRequest) {
          console.warn('⚠️ 字符串响应解析失败:', e)
        }
        // 如果解析失败，保持原样
      }
    }
    
    // 详细日志：记录解析后的数据结构
    if (isSearchRequest && res) {
      console.log('📊 解析后的数据结构:', {
        hasCode: 'code' in res,
        hasMessage: 'message' in res,
        hasData: 'data' in res,
        code: res.code,
        message: res.message,
        dataType: typeof res.data,
        dataIsArray: Array.isArray(res.data),
        dataLength: Array.isArray(res.data) ? res.data.length : 'N/A'
      })
    }
    
    // 修复搜索接口的编码问题
    if (isSearchRequest && res && res.data && Array.isArray(res.data)) {
      console.log('🔧 开始修复编码问题...')
      
      res.data = res.data.map((item: any, index: number) => {
        const originalTitle = item.title
        const originalContentSummary = item.contentSummary
        const originalAuthorName = item.authorName
        
        // 详细日志：记录修复前的数据
        if (index === 0) {
          console.log('📝 第一条数据（修复前）:', {
            title: originalTitle,
            titleType: typeof originalTitle,
            titleLength: originalTitle?.length,
            titleChars: originalTitle ? Array.from(originalTitle).slice(0, 20).map(c => ({
              char: c,
              code: c.charCodeAt(0),
              hex: '0x' + c.charCodeAt(0).toString(16).toUpperCase(),
              isGarbled: ['ç', 'å', 'ä', '„', '\u001e', '\u0014'].includes(c)
            })) : [],
            titleBytes: originalTitle ? Array.from(originalTitle).map(c => c.charCodeAt(0) & 0xFF) : [],
            titleJSON: JSON.stringify(originalTitle)
          })
        }
        
        // 修复编码（第一条数据启用详细日志）
        const enableDebug = index === 0
        if (item.title) {
          item.title = fixEncoding(item.title, enableDebug)
        }
        if (item.contentSummary) {
          item.contentSummary = fixEncoding(item.contentSummary, enableDebug)
        }
        if (item.authorName) {
          item.authorName = fixEncoding(item.authorName, enableDebug)
        }
        if (item.tags && Array.isArray(item.tags)) {
          item.tags = item.tags.map((tag: string) => fixEncoding(tag, false))
        }
        
        // 详细日志：记录修复后的数据
        if (index === 0) {
          const titleChanged = originalTitle !== item.title
          const summaryChanged = originalContentSummary !== item.contentSummary
          const authorChanged = originalAuthorName !== item.authorName
          
          if (titleChanged || summaryChanged || authorChanged) {
            console.log('✅ 编码修复结果:', {
              titleChanged,
              summaryChanged,
              authorChanged,
              title: {
                修复前: originalTitle,
                修复后: item.title,
                字符码对比: {
                  修复前: originalTitle ? Array.from(originalTitle).slice(0, 10).map(c => c.charCodeAt(0)) : [],
                  修复后: item.title ? Array.from(item.title).slice(0, 10).map(c => c.charCodeAt(0)) : []
                },
                字节对比: {
                  修复前: originalTitle ? Array.from(originalTitle).map(c => c.charCodeAt(0) & 0xFF).slice(0, 10) : [],
                  修复后: item.title ? Array.from(item.title).map(c => c.charCodeAt(0) & 0xFF).slice(0, 10) : []
                }
              }
            })
          } else {
            console.log('ℹ️ 未检测到编码问题，数据无需修复')
          }
          
          console.log('📝 第一条数据（修复后）:', {
            title: item.title,
            titleType: typeof item.title,
            titleLength: item.title?.length,
            titleChars: item.title ? Array.from(item.title).slice(0, 20).map(c => ({
              char: c,
              code: c.charCodeAt(0),
              hex: '0x' + c.charCodeAt(0).toString(16).toUpperCase()
            })) : [],
            titleJSON: JSON.stringify(item.title)
          })
        }
        
        return item
      })
      
      console.log(`✅ 编码修复完成，共处理 ${res.data.length} 条数据`)
    }
    
    // 详细日志：记录最终返回的数据
    if (isSearchRequest && res && res.data && Array.isArray(res.data) && res.data.length > 0) {
      const firstItem = res.data[0]
      console.log('📤 最终返回的数据（第一条）:', {
        noteId: firstItem.noteId || firstItem.id,
        title: firstItem.title,
        titleType: typeof firstItem.title,
        titleLength: firstItem.title?.length,
        titleBytes: firstItem.title ? Array.from(firstItem.title).map(c => c.charCodeAt(0) & 0xFF) : [],
        titleUTF8Bytes: firstItem.title ? new TextEncoder().encode(firstItem.title) : [],
        titleJSON: JSON.stringify(firstItem.title),
        contentSummary: firstItem.contentSummary?.substring(0, 50) + '...',
        authorName: firstItem.authorName
      })
    }
    
    // 如果是标准格式 {code, message, data}
    if (res && typeof res === 'object' && 'code' in res) {
      // 如果 code 不是 200，则视为错误
      if (res.code !== 200) {
        if (isSearchRequest) {
          console.error('❌ 搜索接口返回错误:', {
            code: res.code,
            message: res.message
          })
          console.groupEnd()
        }
        ElMessage.error(res.message || '请求失败')
        return Promise.reject(new Error(res.message || '请求失败'))
      }
      
      if (isSearchRequest) {
        console.log('✅ 响应处理完成，返回数据')
        console.groupEnd()
      }
      return res.data
    }
    
    // 如果不是标准格式（如登录接口返回 {token: "..."}，用户信息接口返回对象），直接返回
    if (isSearchRequest) {
      console.log('✅ 响应处理完成（非标准格式），直接返回')
      console.groupEnd()
    }
    return res
  },
  (error) => {
    // HTTP 状态码错误处理
    if (error.response) {
      const { status, data } = error.response
      
      // 调试日志（仅用于登录请求）
      if (error.config?.url?.includes('/login')) {
        console.error('响应拦截器 - 登录错误:', {
          status: status,
          data: data,
          requestData: error.config.data
        })
      }
      
      switch (status) {
        case 400:
          // 400 错误：可能是请求格式问题，后端返回的 error 字段
          let errorMessage = '请求格式错误'
          if (data) {
            if (typeof data === 'string') {
              errorMessage = data
            } else if (data.error) {
              errorMessage = data.error
            } else if (data.message) {
              errorMessage = data.message
            }
          }
          // 不在这里显示错误，让调用方处理（Login.vue 会显示管理员专用错误消息）
          return Promise.reject(new Error(errorMessage))
        case 401:
          ElMessage.error('未授权，请重新登录')
          const authStore = useAuthStore()
          authStore.logout()
          // 跳转到登录页
          window.location.href = '/login'
          break
        case 403:
          ElMessage.error('权限不足')
          break
        case 404:
          ElMessage.error('请求的资源不存在')
          break
        case 500:
          ElMessage.error('服务器错误')
          break
        default:
          ElMessage.error(data?.message || data?.error || '请求失败')
      }
    } else {
      ElMessage.error('网络错误，请检查网络连接')
    }
    
    return Promise.reject(error)
  }
)

export default request

