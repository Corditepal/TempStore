import { ref, onMounted } from 'vue'
import { ElMessage } from 'element-plus'

export function useTable<T = any>(fetchFn: () => Promise<T[]>) {
  const loading = ref(false)
  const data = ref<T[]>([])
  const error = ref<Error | null>(null)

  const loadData = async () => {
    loading.value = true
    error.value = null
    try {
      const result = await fetchFn()
      data.value = result
    } catch (err: any) {
      error.value = err
      ElMessage.error(err.message || '加载数据失败')
      data.value = []
    } finally {
      loading.value = false
    }
  }

  onMounted(() => {
    loadData()
  })

  return {
    loading,
    data,
    error,
    loadData
  }
}

