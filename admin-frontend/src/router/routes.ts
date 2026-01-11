import type { RouteRecordRaw } from 'vue-router'

export const routes: RouteRecordRaw[] = [
  {
    path: '/login',
    name: 'Login',
    component: () => import('@/views/Login.vue'),
    meta: { requiresAuth: false }
  },
  {
    path: '/',
    component: () => import('@/components/layout/AdminLayout.vue'),
    // ⚠️ 暂时完全开放权限，无需登录和管理员权限
    // meta: { requiresAuth: true, requiresAdmin: true },
    meta: { requiresAuth: false, requiresAdmin: false },
    redirect: '/dashboard',
    children: [
      {
        path: 'dashboard',
        name: 'Dashboard',
        component: () => import('@/views/Dashboard.vue'),
        meta: { title: '工具栏', icon: 'House' }
      },
      {
        path: 'users',
        name: 'UserManagement',
        component: () => import('@/views/UserManagement.vue'),
        meta: { title: '用户管理', icon: 'User' }
      },
      {
        path: 'notes',
        name: 'NoteManagement',
        component: () => import('@/views/NoteManagement.vue'),
        meta: { title: '笔记管理', icon: 'Document' }
      },
      {
        path: 'comments',
        name: 'CommentManagement',
        component: () => import('@/views/CommentManagement.vue'),
        meta: { title: '评论管理', icon: 'ChatLineRound' }
      },
      {
        path: 'search',
        name: 'Search',
        component: () => import('@/views/Search.vue'),
        meta: { title: '搜索', icon: 'Search' }
      },
      {
        path: 'sensitive',
        name: 'Sensitive',
        component: () => import('@/views/Sensitive.vue'),
        meta: { title: '敏感词审核', icon: 'Warning' }
      }
    ]
  }
]

