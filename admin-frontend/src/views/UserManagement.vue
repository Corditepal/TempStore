<template>
  <div class="user-management">
    <div class="page-header">
      <h1 class="page-title">用户管理</h1>
      <p class="page-subtitle">管理系统用户信息</p>
    </div>
    
    <el-card class="content-card" shadow="never">
      <template #header>
        <div class="card-header">
          <span class="card-title">用户列表</span>
          <el-input
            v-model="searchKeyword"
            placeholder="搜索学号"
            style="width: 280px"
            clearable
            size="default"
            @input="handleSearch"
          >
            <template #prefix>
              <el-icon><Search /></el-icon>
            </template>
          </el-input>
        </div>
      </template>
      
      <AdminTable
        :data="data"
        :columns="userSchema.columns"
        :actions="userSchema.actions"
        :loading="loading"
        @action="handleAction"
      />
    </el-card>
    
    <!-- 编辑对话框 -->
    <el-dialog
      v-model="editDialogVisible"
      title="编辑用户"
      width="520px"
      class="edit-dialog"
    >
      <el-form
        ref="editFormRef"
        :model="editForm"
        :rules="editRules"
        label-width="80px"
      >
        <el-form-item label="用户名" prop="username">
          <el-input v-model="editForm.username" />
        </el-form-item>
        <el-form-item label="邮箱" prop="email">
          <el-input v-model="editForm.email" />
        </el-form-item>
        <el-form-item label="学号" prop="studentNumber">
          <el-input v-model="editForm.studentNumber" />
        </el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button @click="editDialogVisible = false">取消</el-button>
          <el-button type="primary" @click="handleSave">保存</el-button>
        </div>
      </template>
    </el-dialog>
    
    <!-- 查看笔记对话框 -->
    <el-dialog
      v-model="notesDialogVisible"
      :title="`${currentUser?.username || ''} 的笔记`"
      width="800px"
      class="notes-dialog"
    >
      <div v-loading="notesLoading" class="notes-content">
        <el-empty v-if="!notesLoading && notes.length === 0" description="该用户暂无笔记" />
        <el-table v-else :data="notes" border stripe>
          <el-table-column prop="id" label="ID" width="80" />
          <el-table-column prop="preview" label="标题" min-width="200" show-overflow-tooltip />
          <el-table-column prop="tag" label="标签" width="120" />
          <el-table-column prop="notebook" label="笔记本" width="150" show-overflow-tooltip />
          <el-table-column prop="space" label="笔记空间" width="150" show-overflow-tooltip />
          <el-table-column label="创建时间" width="180">
            <template #default="{ row }">
              {{ row.createdAt ? new Date(row.createdAt).toLocaleString('zh-CN') : '-' }}
            </template>
          </el-table-column>
        </el-table>
        
        <!-- 分页 -->
        <div v-if="notes.length > 0" class="notes-pagination">
          <el-pagination
            v-model:current-page="notesPage"
            v-model:page-size="notesPageSize"
            :page-sizes="[10, 20, 50, 100]"
            :total="notesTotal"
            layout="total, sizes, prev, pager, next, jumper"
            @size-change="handleNotesPageSizeChange"
            @current-change="handleNotesPageChange"
          />
        </div>
      </div>
      <template #footer>
        <div class="dialog-footer">
          <el-button @click="notesDialogVisible = false">关闭</el-button>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Search } from '@element-plus/icons-vue'
import AdminTable from '@/components/table/AdminTable.vue'
import { userSchema } from '@/schemas/user.schema'
import { getUserList, updateUser, deleteUser, type UserAdminVO } from '@/api/user.api'
import { getNoteList, type NoteAdminSummary } from '@/api/note.api'
import { useTable } from '@/hooks/useTable'
import { useConfirm } from '@/hooks/useConfirm'

const searchKeyword = ref('')
const editDialogVisible = ref(false)
const editForm = ref({
  id: 0,
  username: '',
  email: '',
  studentNumber: ''
})

const editFormRef = ref()
const editRules = {
  username: [{ required: true, message: '请输入用户名', trigger: 'blur' }],
  email: [{ required: true, message: '请输入邮箱', trigger: 'blur' }],
  studentNumber: [{ required: true, message: '请输入学号', trigger: 'blur' }]
}

const { loading, data, loadData } = useTable<UserAdminVO>(() => {
  return getUserList(searchKeyword.value || undefined)
})

const { confirmDelete } = useConfirm()

// 笔记查看相关
const notesDialogVisible = ref(false)
const currentUser = ref<UserAdminVO | null>(null)
const notes = ref<NoteAdminSummary[]>([])
const notesLoading = ref(false)
const notesPage = ref(1)
const notesPageSize = ref(20)
const notesTotal = ref(0)

const handleSearch = () => {
  loadData()
}

const handleAction = async (action: string, row: UserAdminVO) => {
  if (action === 'viewNotes') {
    currentUser.value = row
    notesDialogVisible.value = true
    notesPage.value = 1
    loadUserNotes()
  } else if (action === 'edit') {
    editForm.value = {
      id: row.id,
      username: row.username,
      email: row.email,
      studentNumber: row.studentId
    }
    editDialogVisible.value = true
  } else if (action === 'delete') {
    const confirmed = await confirmDelete('确定要删除该用户吗？此操作将删除用户的所有数据')
    if (confirmed) {
      try {
        await deleteUser(row.id)
        ElMessage.success('删除成功')
        loadData()
      } catch (error) {
        console.error('删除失败:', error)
      }
    }
  }
}

const loadUserNotes = async () => {
  if (!currentUser.value) return
  
  notesLoading.value = true
  try {
    const result = await getNoteList({
      author: currentUser.value.username,
      page: notesPage.value,
      size: notesPageSize.value
    })
    notes.value = result
    // 注意：如果后端返回了总数，需要设置 notesTotal.value
    // 目前后端可能没有返回总数，所以这里使用数组长度作为估算
    notesTotal.value = result.length >= notesPageSize.value ? result.length * notesPage.value : result.length
  } catch (error) {
    console.error('加载笔记失败:', error)
    ElMessage.error('加载笔记失败')
    notes.value = []
  } finally {
    notesLoading.value = false
  }
}

const handleNotesPageChange = (page: number) => {
  notesPage.value = page
  loadUserNotes()
}

const handleNotesPageSizeChange = (size: number) => {
  notesPageSize.value = size
  notesPage.value = 1
  loadUserNotes()
}

const handleSave = async () => {
  if (!editFormRef.value) return
  
  await editFormRef.value.validate(async (valid) => {
    if (valid) {
      try {
        await updateUser(editForm.value.id, {
          username: editForm.value.username,
          email: editForm.value.email,
          studentNumber: editForm.value.studentNumber
        })
        ElMessage.success('更新成功')
        editDialogVisible.value = false
        loadData()
      } catch (error) {
        console.error('更新失败:', error)
      }
    }
  })
}

onMounted(() => {
  loadData()
})
</script>

<style scoped>
.user-management {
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

.edit-dialog :deep(.el-dialog__header) {
  padding: 24px 24px 20px;
  border-bottom: 1px solid #f0f0f0;
}

.edit-dialog :deep(.el-dialog__title) {
  font-size: 18px;
  font-weight: 600;
  color: #1a1d29;
}

.dialog-footer {
  display: flex;
  justify-content: flex-end;
  gap: 12px;
}

.notes-dialog :deep(.el-dialog__header) {
  padding: 24px 24px 20px;
  border-bottom: 1px solid #f0f0f0;
}

.notes-dialog :deep(.el-dialog__title) {
  font-size: 18px;
  font-weight: 600;
  color: #1a1d29;
}

.notes-content {
  min-height: 200px;
}

.notes-pagination {
  margin-top: 20px;
  display: flex;
  justify-content: flex-end;
}
</style>

