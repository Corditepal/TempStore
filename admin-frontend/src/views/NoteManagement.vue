<template>
  <div class="note-management">
    <div class="page-header">
      <h1 class="page-title">笔记管理</h1>
      <p class="page-subtitle">管理系统中的笔记内容</p>
    </div>
    
    <el-card class="content-card" shadow="never">
      <template #header>
        <div class="card-header">
          <span class="card-title">笔记列表</span>
          <div class="filters">
            <el-input
              v-model="filters.author"
              placeholder="作者"
              style="width: 160px; margin-right: 12px"
              clearable
              size="default"
            />
            <el-input
              v-model="filters.tag"
              placeholder="标签"
              style="width: 160px; margin-right: 12px"
              clearable
              size="default"
            />
            <el-button type="primary" @click="handleSearch" :icon="Search">搜索</el-button>
          </div>
        </div>
      </template>
      
      <AdminTable
        :data="data"
        :columns="noteSchema.columns"
        :actions="noteSchema.actions"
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
    
    <!-- 查看笔记对话框 -->
    <el-dialog
      v-model="viewDialogVisible"
      :title="`笔记详情 - ${currentNote?.preview || ''}`"
      width="900px"
      class="note-view-dialog"
    >
      <div v-loading="viewLoading" class="note-view-content">
        <el-descriptions v-if="currentNote" :column="2" border>
          <el-descriptions-item label="笔记ID">{{ currentNote.id }}</el-descriptions-item>
          <el-descriptions-item label="标题">{{ currentNote.preview }}</el-descriptions-item>
          <el-descriptions-item label="作者">{{ currentNote.author }}</el-descriptions-item>
          <el-descriptions-item label="标签">{{ currentNote.tag || '-' }}</el-descriptions-item>
          <el-descriptions-item label="笔记空间">{{ currentNote.space || '-' }}</el-descriptions-item>
          <el-descriptions-item label="笔记本">{{ currentNote.notebook || '-' }}</el-descriptions-item>
          <el-descriptions-item label="创建时间" :span="2">
            {{ currentNote.createdAt ? new Date(currentNote.createdAt).toLocaleString('zh-CN') : '-' }}
          </el-descriptions-item>
        </el-descriptions>
        
        <div v-if="fileUrl" class="file-preview-section">
          <el-divider>文件预览</el-divider>
          <div class="file-actions">
            <el-button type="primary" @click="openFileUrl">在新窗口打开</el-button>
            <el-button @click="copyFileUrl">复制链接</el-button>
          </div>
          <div class="file-url-display">
            <el-input v-model="fileUrl" readonly>
              <template #append>
                <el-button @click="copyFileUrl">复制</el-button>
              </template>
            </el-input>
          </div>
          <div class="file-preview">
            <iframe
              v-if="fileUrl && isMarkdownFile"
              :src="fileUrl"
              frameborder="0"
              class="preview-iframe"
            />
            <div v-else-if="fileUrl" class="preview-placeholder">
              <el-icon :size="48"><Document /></el-icon>
              <p>文件类型：{{ currentNoteFileType || '未知' }}</p>
              <p>点击上方按钮在新窗口打开文件</p>
            </div>
          </div>
        </div>
        
        <div v-else class="file-url-section">
          <el-divider>文件访问</el-divider>
          <el-alert
            type="info"
            :closable="false"
            show-icon
          >
            <template #title>
              <span>无法获取文件 URL</span>
            </template>
            <template #default>
              <p>笔记的文件名信息不可用，无法生成文件访问链接。</p>
              <p>如需查看文件内容，请联系系统管理员。</p>
            </template>
          </el-alert>
        </div>
      </div>
      <template #footer>
        <div class="dialog-footer">
          <el-button @click="viewDialogVisible = false">关闭</el-button>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, computed } from 'vue'
import { ElMessage } from 'element-plus'
import { Search, Document } from '@element-plus/icons-vue'
import AdminTable from '@/components/table/AdminTable.vue'
import { noteSchema } from '@/schemas/note.schema'
import { getNoteList, deleteNote, getFileUrl, type NoteAdminSummary, type FileUrlRequest } from '@/api/note.api'
import { useConfirm } from '@/hooks/useConfirm'

const filters = ref({
  author: '',
  tag: ''
})

const currentPage = ref(1)
const pageSize = ref(20)
const total = ref(0)
const loading = ref(false)
const data = ref<NoteAdminSummary[]>([])

const { confirmDelete } = useConfirm()

// 查看笔记相关
const viewDialogVisible = ref(false)
const viewLoading = ref(false)
const currentNote = ref<NoteAdminSummary | null>(null)
const fileUrl = ref<string>('')
const currentNoteFileType = ref<string>('')

// 判断是否为 Markdown 文件
const isMarkdownFile = computed(() => {
  return currentNoteFileType.value?.toLowerCase().includes('markdown') ||
         currentNoteFileType.value?.toLowerCase().includes('md') ||
         fileUrl.value?.toLowerCase().endsWith('.md')
})

const loadData = async () => {
  loading.value = true
  try {
    const result = await getNoteList({
      author: filters.value.author || undefined,
      tag: filters.value.tag || undefined,
      page: currentPage.value,
      size: pageSize.value
    })
    data.value = result
    // 注意：如果后端返回了总数，需要设置 total.value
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

const handleAction = async (action: string, row: NoteAdminSummary) => {
  if (action === 'view') {
    currentNote.value = row
    viewDialogVisible.value = true
    fileUrl.value = ''
    currentNoteFileType.value = ''
    await loadNoteFileUrl()
  } else if (action === 'delete') {
    const confirmed = await confirmDelete('确定要删除该笔记吗？')
    if (confirmed) {
      try {
        await deleteNote(row.id)
        ElMessage.success('删除成功')
        loadData()
      } catch (error) {
        console.error('删除失败:', error)
      }
    }
  }
}

const loadNoteFileUrl = async () => {
  if (!currentNote.value) return
  
  // 注意：NoteAdminSummary 中没有 filename 字段
  // 这里尝试通过其他方式获取，或者显示提示信息
  // 由于后端没有提供获取笔记详情的接口，我们无法直接获取 filename
  // 所以这里先显示基本信息，文件 URL 部分显示提示信息
  
  viewLoading.value = true
  try {
    // 由于无法获取 filename，这里不调用 getFileUrl
    // 实际项目中，应该添加一个获取笔记详情的 API
    ElMessage.warning('无法获取文件 URL：笔记详情接口未实现')
  } catch (error) {
    console.error('获取文件 URL 失败:', error)
    ElMessage.error('获取文件 URL 失败')
  } finally {
    viewLoading.value = false
  }
}

const openFileUrl = () => {
  if (fileUrl.value) {
    window.open(fileUrl.value, '_blank')
  }
}

const copyFileUrl = async () => {
  if (!fileUrl.value) {
    ElMessage.warning('没有可复制的链接')
    return
  }
  
  try {
    await navigator.clipboard.writeText(fileUrl.value)
    ElMessage.success('链接已复制到剪贴板')
  } catch (error) {
    console.error('复制失败:', error)
    ElMessage.error('复制失败，请手动复制')
  }
}

onMounted(() => {
  loadData()
})
</script>

<style scoped>
.note-management {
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

.note-view-dialog :deep(.el-dialog__header) {
  padding: 24px 24px 20px;
  border-bottom: 1px solid #f0f0f0;
}

.note-view-dialog :deep(.el-dialog__title) {
  font-size: 18px;
  font-weight: 600;
  color: #1a1d29;
}

.note-view-content {
  min-height: 200px;
}

.file-preview-section {
  margin-top: 20px;
}

.file-actions {
  margin-bottom: 12px;
  display: flex;
  gap: 12px;
}

.file-url-display {
  margin-bottom: 16px;
}

.file-preview {
  margin-top: 16px;
  border: 1px solid #f0f0f0;
  border-radius: 8px;
  overflow: hidden;
  min-height: 400px;
}

.preview-iframe {
  width: 100%;
  height: 600px;
  border: none;
}

.preview-placeholder {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 60px 20px;
  color: #909399;
  text-align: center;
}

.preview-placeholder p {
  margin: 8px 0;
  font-size: 14px;
}

.file-url-section {
  margin-top: 20px;
}
</style>

