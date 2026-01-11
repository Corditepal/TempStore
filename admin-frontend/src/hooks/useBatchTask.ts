import { ref } from 'vue'

export interface BatchTaskOptions {
  concurrency?: number
  onProgress?: (completed: number, total: number) => void
  onComplete?: (results: any[]) => void
  onError?: (error: Error) => void
}

export function useBatchTask<T = any, R = any>(
  taskFn: (item: T) => Promise<R>,
  options: BatchTaskOptions = {}
) {
  const loading = ref(false)
  const progress = ref(0)
  const results = ref<R[]>([])

  const execute = async (items: T[]): Promise<R[]> => {
    loading.value = true
    progress.value = 0
    results.value = []

    const concurrency = options.concurrency || 3
    const total = items.length
    const taskResults: R[] = []

    // 创建任务队列
    const queue: Promise<void>[] = []
    let completed = 0

    for (let i = 0; i < items.length; i++) {
      const item = items[i]
      
      const task = taskFn(item)
        .then((result) => {
          taskResults[i] = result
          completed++
          progress.value = Math.round((completed / total) * 100)
          options.onProgress?.(completed, total)
        })
        .catch((error) => {
          taskResults[i] = error as any
          completed++
          progress.value = Math.round((completed / total) * 100)
          options.onProgress?.(completed, total)
          options.onError?.(error)
        })

      queue.push(task)

      // 控制并发数
      if (queue.length >= concurrency) {
        await Promise.race(queue)
        queue.splice(queue.findIndex(p => p === task), 1)
      }
    }

    // 等待所有任务完成
    await Promise.all(queue)

    results.value = taskResults
    loading.value = false
    options.onComplete?.(taskResults)

    return taskResults
  }

  return {
    loading,
    progress,
    results,
    execute
  }
}

