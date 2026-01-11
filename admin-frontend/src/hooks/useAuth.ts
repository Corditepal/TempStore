import { useAuthStore } from '@/stores/auth.store'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import type { LoginRequest } from '@/api/auth.api'

export function useAuth() {
  const authStore = useAuthStore()
  const router = useRouter()

  const handleLogin = async (credentials: LoginRequest) => {
    try {
      await authStore.loginAction(credentials)
      ElMessage.success('登录成功')
      router.push('/dashboard')
    } catch (error: any) {
      // 不在这里显示错误，让调用方（Login.vue）显示管理员专用错误消息
      throw error
    }
  }

  const handleLogout = () => {
    authStore.logout()
    ElMessage.success('已退出登录')
    router.push('/login')
  }

  return {
    handleLogin,
    handleLogout,
    isAuthenticated: authStore.isAuthenticated,
    user: authStore.user
  }
}

