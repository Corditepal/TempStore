import type { Router } from 'vue-router'
import { useAuthStore } from '@/stores/auth.store'
import { ElMessage } from 'element-plus'

export function setupRouterGuard(router: Router) {
  router.beforeEach(async (to, from, next) => {
    try {
      const authStore = useAuthStore()
      
      // ⚠️ 暂时完全开放权限，无需登录和管理员权限检查
      // 如果是首次访问且需要认证，先初始化
      // if (to.meta.requiresAuth && !authStore.user && authStore.token) {
      //   try {
      //     await authStore.fetchUser()
      //   } catch (error) {
      //     // 初始化失败，清除无效 token
      //     console.error('路由守卫初始化失败:', error)
      //   }
      // }
      
      // 需要认证的路由
      // if (to.meta.requiresAuth) {
      //   if (!authStore.token) {
      //     ElMessage.warning('请先登录')
      //     next('/login')
      //     return
      //   }

      //   // 需要管理员权限的路由
      //   // ⚠️ 暂时屏蔽管理员权限检查
      //   // if (to.meta.requiresAdmin) {
      //   //   // 如果还没有用户信息，先获取
      //   //   if (!authStore.user) {
      //   //     try {
      //   //       await authStore.fetchUser()
      //   //     } catch (error) {
      //   //       console.error('获取用户信息失败:', error)
      //   //       ElMessage.error('权限验证失败，请重新登录')
      //   //       next('/login')
      //   //       return
      //   //     }
      //   //   }

      //   //   // 验证是否为管理员
      //   //   if (!authStore.isAdmin) {
      //   //     ElMessage.error('权限不足，需要管理员权限')
      //   //     next('/login')
      //   //     return
      //   //   }
      //   // }
      // }

      // 已登录用户访问登录页，重定向到首页
      if (to.path === '/login' && authStore.isAuthenticated) {
        next('/dashboard')
        return
      }

      next()
    } catch (error) {
      console.error('路由守卫错误:', error)
      // 发生错误时，允许访问登录页
      if (to.path !== '/login') {
        next('/login')
      } else {
        next()
      }
    }
  })
}

