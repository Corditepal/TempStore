import { ElMessageBox } from 'element-plus'

export function useConfirm() {
  const confirm = async (
    message: string = '确定要执行此操作吗？',
    title: string = '提示',
    type: 'warning' | 'info' | 'success' | 'error' = 'warning'
  ): Promise<boolean> => {
    try {
      await ElMessageBox.confirm(message, title, {
        type,
        confirmButtonText: '确定',
        cancelButtonText: '取消'
      })
      return true
    } catch {
      return false
    }
  }

  const confirmDelete = async (message: string = '确定要删除吗？此操作不可恢复'): Promise<boolean> => {
    return confirm(message, '删除确认', 'warning')
  }

  return {
    confirm,
    confirmDelete
  }
}

