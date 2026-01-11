import { createApp } from 'vue'
import ElementPlus from 'element-plus'
import 'element-plus/dist/index.css'
import * as ElementPlusIconsVue from '@element-plus/icons-vue'
import { bootstrap } from './app'
import App from './App.vue'
import { vPermission } from './directives/permission'

async function init() {
  const { pinia, router } = await bootstrap()
  
  const app = createApp(App)
  
  // 先注册 Pinia，这样才能在指令和路由守卫中使用 store
  app.use(pinia)
  
  // 初始化认证状态（在 Pinia 注册后）
  const { useAuthStore } = await import('@/stores/auth.store')
  const authStore = useAuthStore()
  try {
    await authStore.init()
  } catch (error) {
    console.warn('认证初始化失败:', error)
    // 继续启动，不影响页面显示
  }
  
  // 注册 Element Plus 图标
  for (const [key, component] of Object.entries(ElementPlusIconsVue)) {
    app.component(key, component)
  }
  
  // 注册权限指令
  app.directive('permission', vPermission)
  
  app.use(router)
  app.use(ElementPlus)
  
  app.mount('#app')
}

init()

