import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { login, getCurrentUser, type UserInfo } from '@/api/auth.api'
import type { LoginRequest } from '@/api/auth.api'

export const useAuthStore = defineStore('auth', () => {
  // Safari 兼容：安全地获取 localStorage
  let initialToken = ''
  try {
    initialToken = localStorage.getItem('admin_token') || ''
  } catch (e) {
    console.warn('无法访问 localStorage:', e)
    initialToken = ''
  }
  
  const token = ref<string>(initialToken)
  const user = ref<UserInfo | null>(null)
  const isAdmin = ref<boolean>(false)

  // 计算属性
  const isAuthenticated = computed(() => !!token.value)

  // 登录
  const loginAction = async (credentials: LoginRequest) => {
    try {
      const response = await login(credentials)
      token.value = response.token
      
      // Safari 兼容：安全地设置 localStorage
      try {
        localStorage.setItem('admin_token', response.token)
      } catch (e) {
        console.warn('无法保存 token 到 localStorage:', e)
        // 即使 localStorage 失败，也继续登录流程（token 在内存中）
      }
      
      // 获取用户信息验证管理员权限
      await fetchUser()
      
      return response
    } catch (error) {
      throw error
    }
  }

  // 获取用户信息
  const fetchUser = async () => {
    try {
      const userInfo = await getCurrentUser()
      user.value = userInfo
      // 根据后端返回的 isAdmin 字段判断是否为管理员
      isAdmin.value = userInfo.isAdmin === true
      
      // ⚠️ 暂时屏蔽管理员权限检查
      // 如果不是管理员，清除 token 并抛出错误
      // if (!isAdmin.value) {
      //   logout()
      //   throw new Error('无管理员权限')
      // }
      
      return userInfo
    } catch (error) {
      // 如果获取失败，清除 token
      logout()
      throw error
    }
  }

  // 登出
  const logout = () => {
    token.value = ''
    user.value = null
    isAdmin.value = false
    
    // Safari 兼容：安全地清除 localStorage
    try {
      localStorage.removeItem('admin_token')
    } catch (e) {
      console.warn('无法清除 localStorage:', e)
    }
  }

  // 初始化（从 localStorage 恢复 token）
  const init = async () => {
    try {
      // Safari 兼容：使用 try-catch 包裹 localStorage 访问
      let storedToken = ''
      try {
        storedToken = localStorage.getItem('admin_token') || ''
      } catch (e) {
        // Safari 可能阻止 localStorage 访问
        console.warn('无法访问 localStorage:', e)
        storedToken = ''
      }
      
      if (storedToken) {
        token.value = storedToken
        try {
          await fetchUser()
        } catch (error) {
          // 如果 token 无效，清除
          console.error('初始化时获取用户信息失败:', error)
          logout()
        }
      }
    } catch (error) {
      console.error('初始化失败:', error)
      logout()
    }
  }

  return {
    token,
    user,
    isAdmin,
    isAuthenticated,
    loginAction,
    fetchUser,
    logout,
    init
  }
})

