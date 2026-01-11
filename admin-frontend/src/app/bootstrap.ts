import { createPinia } from 'pinia'
import router from '@/router'

export async function bootstrap() {
  // 初始化 Pinia
  const pinia = createPinia()
  
  return {
    pinia,
    router
  }
}

