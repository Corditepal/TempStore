import { defineStore } from 'pinia'
import { ref } from 'vue'

export const useUIStore = defineStore('ui', () => {
  const loading = ref<boolean>(false)
  const dialogVisible = ref<boolean>(false)
  const dialogTitle = ref<string>('')
  const dialogContent = ref<string>('')

  const setLoading = (value: boolean) => {
    loading.value = value
  }

  const showDialog = (title: string, content: string) => {
    dialogTitle.value = title
    dialogContent.value = content
    dialogVisible.value = true
  }

  const hideDialog = () => {
    dialogVisible.value = false
    dialogTitle.value = ''
    dialogContent.value = ''
  }

  return {
    loading,
    dialogVisible,
    dialogTitle,
    dialogContent,
    setLoading,
    showDialog,
    hideDialog
  }
})

