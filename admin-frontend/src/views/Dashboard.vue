<template>
  <div class="dashboard">
    <div class="dashboard-header">
      <h1 class="dashboard-title">工具栏</h1>
      <p class="dashboard-subtitle">系统概览与数据统计</p>
    </div>
    
    <el-row :gutter="20" class="stats-row" v-loading="loading">
      <el-col :xs="24" :sm="12" :md="6">
        <div class="stat-card stat-card-blue">
          <div class="stat-icon">
            <el-icon :size="32"><User /></el-icon>
          </div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.users !== null ? stats.users : '-' }}</div>
            <div class="stat-label">用户总数</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="12" :md="6">
        <div class="stat-card stat-card-purple">
          <div class="stat-icon">
            <el-icon :size="32"><Document /></el-icon>
          </div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.notes !== null ? stats.notes : '-' }}</div>
            <div class="stat-label">笔记总数</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="12" :md="6">
        <div class="stat-card stat-card-green">
          <div class="stat-icon">
            <el-icon :size="32"><ChatLineRound /></el-icon>
          </div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.comments !== null ? stats.comments : '-' }}</div>
            <div class="stat-label">评论总数</div>
          </div>
        </div>
      </el-col>
      <el-col :xs="24" :sm="12" :md="6">
        <div class="stat-card stat-card-orange">
          <div class="stat-icon">
            <el-icon :size="32"><Warning /></el-icon>
          </div>
          <div class="stat-content">
            <div class="stat-value">{{ stats.pending !== null ? stats.pending : '-' }}</div>
            <div class="stat-label">待审核</div>
          </div>
        </div>
      </el-col>
    </el-row>
    
    <el-card class="welcome-card" shadow="never">
      <template #header>
        <div class="card-header">
          <el-icon :size="20"><InfoFilled /></el-icon>
          <span>欢迎使用管理后台</span>
        </div>
      </template>
      <div class="welcome-content">
        <p>这是一个基于 Vue 3 + Element Plus 的现代化管理后台系统</p>
        <p class="welcome-tips">您可以通过左侧菜单访问各个功能模块</p>
      </div>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { User, Document, ChatLineRound, Warning, InfoFilled } from '@element-plus/icons-vue'

const stats = ref({
  users: null as number | null,
  notes: null as number | null,
  comments: null as number | null,
  pending: null as number | null
})

const loading = ref(false)

const loadStats = async () => {
  loading.value = true
  try {
    // 直接使用备用方案：通过获取所有列表并 count 的方式获取统计数据
    await loadStatsFallback()
  } catch (error: any) {
    console.error('加载统计数据失败:', error)
    ElMessage.error(error.message || '加载统计数据失败')
  } finally {
    loading.value = false
  }
}

// 通过获取所有列表并 count 的方式获取统计数据
const loadStatsFallback = async () => {
  try {
    console.log('📊 使用备用方案获取统计数据...')
    
    // 并行请求所有数据
    const [usersRes, notesRes, commentsRes, pendingRes] = await Promise.allSettled([
      // 用户列表：获取所有用户（不传参数获取全部）
      import('@/api/user.api').then(m => m.getUserList()),
      // 笔记列表：获取所有笔记（使用足够大的 size 值，如 10000）
      // 然后通过 count 获取总数
      import('@/api/note.api').then(async (m) => {
        // 获取所有笔记列表
        const allNotes = await m.getNoteList({ page: 1, size: 10000 })
        // 返回列表长度作为总数
        return allNotes
      }),
      // 评论列表：获取所有评论（使用足够大的 size 值）
      import('@/api/comment.api').then(async (m) => {
        const allComments = await m.getCommentList({ page: 1, size: 10000 })
        return allComments
      }),
      // 待审核列表：获取全部
      import('@/api/sensitive.api').then(m => m.getPendingModerations())
    ])
    
    // 获取总数：通过数组 length 计算
    const users = usersRes.status === 'fulfilled' ? usersRes.value.length : 0
    const notes = notesRes.status === 'fulfilled' ? notesRes.value.length : 0
    const comments = commentsRes.status === 'fulfilled' ? commentsRes.value.length : 0
    const pending = pendingRes.status === 'fulfilled' ? pendingRes.value.length : 0
    
    stats.value = {
      users,
      notes,
      comments,
      pending
    }
    
    console.log('📊 统计数据加载完成:', stats.value)
    console.log(`  - 用户总数: ${users}`)
    console.log(`  - 笔记总数: ${notes} (通过获取所有笔记列表并 count)`)
    console.log(`  - 评论总数: ${comments}`)
    console.log(`  - 待审核: ${pending}`)
    
    // 警告：如果数据量超过 10000，可能不准确
    if (notes >= 10000 || comments >= 10000) {
      console.warn('⚠️ 数据量超过 10000，统计可能不准确。建议后端提供统计 API: GET /api/v1/admin/dashboard/stats')
    }
  } catch (error) {
    console.error('❌ 备用方案加载失败:', error)
    // 如果加载失败，保持 null 值，显示 '-'
  }
}

onMounted(() => {
  loadStats()
})
</script>

<style scoped>
.dashboard {
  padding: 0;
}

.dashboard-header {
  margin-bottom: 20px;
}

.dashboard-title {
  font-size: 24px;
  font-weight: 600;
  color: #1a1d29;
  margin: 0 0 6px 0;
  letter-spacing: -0.5px;
}

.dashboard-subtitle {
  font-size: 14px;
  color: #909399;
  margin: 0;
}

.stats-row {
  margin-bottom: 16px;
}

.stat-card {
  background: #fff;
  border-radius: 8px;
  padding: 20px;
  display: flex;
  align-items: center;
  gap: 16px;
  box-shadow: 0 1px 4px rgba(0, 0, 0, 0.04);
  transition: all 0.3s ease;
  border: 1px solid #f0f0f0;
  margin-bottom: 0;
}

.stat-card:hover {
  transform: translateY(-4px);
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.12);
}

.stat-card-blue {
  border-left: 4px solid #3b82f6;
}

.stat-card-blue .stat-icon {
  background: linear-gradient(135deg, #1e3a8a 0%, #3b82f6 100%);
}

.stat-card-purple {
  border-left: 4px solid #3b82f6;
}

.stat-card-purple .stat-icon {
  background: linear-gradient(135deg, #1e40af 0%, #60a5fa 100%);
}

.stat-card-green {
  border-left: 4px solid #67c23a;
}

.stat-card-green .stat-icon {
  background: linear-gradient(135deg, #67c23a 0%, #85ce61 100%);
}

.stat-card-orange {
  border-left: 4px solid #e6a23c;
}

.stat-card-orange .stat-icon {
  background: linear-gradient(135deg, #e6a23c 0%, #ebb563 100%);
}

.stat-icon {
  width: 48px;
  height: 48px;
  border-radius: 10px;
  display: flex;
  align-items: center;
  justify-content: center;
  color: #fff;
  flex-shrink: 0;
}

.stat-content {
  flex: 1;
}

.stat-value {
  font-size: 28px;
  font-weight: 700;
  color: #1a1d29;
  margin-bottom: 6px;
  line-height: 1;
  letter-spacing: -0.5px;
}

.stat-label {
  font-size: 14px;
  color: #909399;
  font-weight: 500;
}

.welcome-card {
  border-radius: 8px;
  border: 1px solid #f0f0f0;
  box-shadow: 0 1px 4px rgba(0, 0, 0, 0.04);
}

.welcome-card :deep(.el-card__body) {
  padding: 16px 20px;
}

.card-header {
  display: flex;
  align-items: center;
  gap: 8px;
  font-weight: 600;
  color: #1a1d29;
}

.welcome-content {
  color: #606266;
  line-height: 1.8;
}

.welcome-content p {
  margin: 8px 0;
}

.welcome-tips {
  color: #909399;
  font-size: 14px;
}
</style>

