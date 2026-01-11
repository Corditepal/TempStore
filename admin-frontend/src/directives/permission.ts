import { usePermission } from '@/hooks/usePermission'
import type { Directive } from 'vue'

export const vPermission: Directive = {
  mounted(el, binding) {
    const { checkPermission } = usePermission()
    const permission = binding.value
    
    if (permission && !checkPermission(permission)) {
      el.style.display = 'none'
      // 或者直接移除元素
      // el.parentNode?.removeChild(el)
    }
  },
  updated(el, binding) {
    const { checkPermission } = usePermission()
    const permission = binding.value
    
    if (permission && !checkPermission(permission)) {
      el.style.display = 'none'
    } else {
      el.style.display = ''
    }
  }
}

