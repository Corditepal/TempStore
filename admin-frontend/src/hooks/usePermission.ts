import { computed } from 'vue'
import { useAuthStore } from '@/stores/auth.store'

// 权限列表（可以根据实际需求扩展）
const permissions = {
  USER_EDIT: true,
  USER_DELETE: true,
  NOTE_DELETE: true,
  COMMENT_DELETE: true,
  SENSITIVE_REVIEW: true
}

export function usePermission() {
  const authStore = useAuthStore()

  const hasPermission = (permission: string): boolean => {
    // 如果是管理员，默认拥有所有权限
    if (authStore.isAdmin) {
      return permissions[permission as keyof typeof permissions] ?? true
    }
    return false
  }

  const checkPermission = (permission: string): boolean => {
    return hasPermission(permission)
  }

  return {
    hasPermission,
    checkPermission
  }
}

