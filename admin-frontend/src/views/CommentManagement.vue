<template>
  <div class="comment-management">
    <div class="page-header">
      <h1 class="page-title">评论管理</h1>
      <p class="page-subtitle">管理系统中的评论内容</p>
    </div>
    
    <el-card class="content-card" shadow="never">
      <template #header>
        <div class="card-header">
          <span class="card-title">评论列表</span>
          <div class="filters">
            <el-date-picker
              v-model="filters.date"
              type="date"
              placeholder="选择日期"
              style="width: 180px; margin-right: 12px"
              format="YYYY-MM-DD"
              value-format="YYYY-MM-DD"
              size="default"
            />
            <el-input
              v-model="filters.publisher"
              placeholder="发布者"
              style="width: 180px; margin-right: 12px"
              clearable
              size="default"
            />
            <el-button type="primary" @click="handleSearch" :icon="Search">搜索</el-button>
          </div>
        </div>
      </template>
      
      <AdminTable
        :data="data"
        :columns="commentSchema.columns"
        :actions="commentSchema.actions"
        :loading="loading"
        @action="handleAction"
      />
      
      <el-pagination
        v-model:current-page="currentPage"
        v-model:page-size="pageSize"
        :page-sizes="[10, 20, 50, 100]"
        :total="total"
        layout="total, sizes, prev, pager, next, jumper"
        @size-change="handleSizeChange"
        @current-change="handlePageChange"
        style="margin-top: 20px; justify-content: flex-end"
      />
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { ElMessage } from 'element-plus'
import { Search } from '@element-plus/icons-vue'
import AdminTable from '@/components/table/AdminTable.vue'
import { commentSchema } from '@/schemas/comment.schema'
import { getCommentList, deleteComment, type CommentAdminVO } from '@/api/comment.api'
import { useConfirm } from '@/hooks/useConfirm'

const filters = ref({
  date: '',
  publisher: ''
})

const currentPage = ref(1)
const pageSize = ref(20)
const total = ref(0)
const loading = ref(false)
const data = ref<CommentAdminVO[]>([])

const { confirmDelete } = useConfirm()

const loadData = async () => {
  loading.value = true
  try {
    const result = await getCommentList({
      date: filters.value.date || undefined,
      publisher: filters.value.publisher || undefined,
      page: currentPage.value,
      size: pageSize.value
    })
    data.value = result
  } catch (error) {
    console.error('加载失败:', error)
  } finally {
    loading.value = false
  }
}

const handleSearch = () => {
  currentPage.value = 1
  loadData()
}

const handlePageChange = () => {
  loadData()
}

const handleSizeChange = () => {
  currentPage.value = 1
  loadData()
}

const handleAction = async (action: string, row: CommentAdminVO) => {
  if (action === 'view') {
    ElMessage.info('查看功能待实现')
  } else if (action === 'delete') {
    const confirmed = await confirmDelete('确定要删除该评论吗？')
    if (confirmed) {
      try {
        await deleteComment(row.id)
        ElMessage.success('删除成功')
        loadData()
      } catch (error) {
        console.error('删除失败:', error)
      }
    }
  }
}

onMounted(() => {
  loadData()
})
</script>

<style scoped>
.comment-management {
  padding: 0;
}

.page-header {
  margin-bottom: 16px;
}

.page-title {
  font-size: 20px;
  font-weight: 600;
  color: #1a1d29;
  margin: 0 0 6px 0;
  letter-spacing: -0.5px;
}

.page-subtitle {
  font-size: 14px;
  color: #909399;
  margin: 0;
}

.content-card {
  border-radius: 8px;
  border: 1px solid #f0f0f0;
  box-shadow: 0 1px 4px rgba(0, 0, 0, 0.04);
}

.content-card :deep(.el-card__body) {
  padding: 16px;
}

.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.card-title {
  font-size: 16px;
  font-weight: 600;
  color: #1a1d29;
}

.filters {
  display: flex;
  align-items: center;
}
</style>

