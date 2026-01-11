import { ref, computed } from 'vue'

export function usePagination(fetchFn: (page: number, size: number) => Promise<any[]>) {
  const currentPage = ref(1)
  const pageSize = ref(20)
  const total = ref(0)
  const data = ref<any[]>([])
  const loading = ref(false)

  const totalPages = computed(() => Math.ceil(total.value / pageSize.value))

  const loadData = async () => {
    loading.value = true
    try {
      const result = await fetchFn(currentPage.value, pageSize.value)
      // 假设后端返回的是分页数据，这里需要根据实际 API 调整
      data.value = result
      // 如果后端返回了总数，需要设置 total.value
    } catch (error) {
      console.error('加载数据失败:', error)
    } finally {
      loading.value = false
    }
  }

  const handlePageChange = (page: number) => {
    currentPage.value = page
    loadData()
  }

  const handleSizeChange = (size: number) => {
    pageSize.value = size
    currentPage.value = 1
    loadData()
  }

  return {
    currentPage,
    pageSize,
    total,
    totalPages,
    data,
    loading,
    loadData,
    handlePageChange,
    handleSizeChange
  }
}

