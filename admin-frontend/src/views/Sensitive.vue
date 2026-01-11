<template>
  <div class="sensitive-page">
    <div class="page-header">
      <h1 class="page-title">敏感词审核</h1>
      <p class="page-subtitle">审核和管理敏感内容</p>
    </div>
    
    <el-tabs v-model="activeTab" class="sensitive-tabs">
      <el-tab-pane label="待审核列表" name="pending">
        <el-card>
          <AdminTable
            :data="pendingData"
            :columns="sensitiveSchema.columns"
            :actions="sensitiveSchema.actions"
            :loading="pendingLoading"
            @action="handlePendingAction"
          />
        </el-card>
      </el-tab-pane>
      
      <el-tab-pane label="检查工具" name="tools">
        <el-card>
          <el-tabs v-model="toolTab">
            <el-tab-pane label="单个检查" name="single">
              <el-form :model="singleForm" label-width="100px" style="max-width: 500px">
                <el-form-item label="笔记ID">
                  <el-input-number v-model="singleForm.noteId" :min="1" />
                </el-form-item>
                <el-form-item>
                  <el-button type="primary" @click="handleSingleCheck">检查</el-button>
                </el-form-item>
              </el-form>
              <div v-if="singleResult" class="result-box">
                <h4>检查结果:</h4>
                <p>状态: {{ singleResult.status }}</p>
                <p v-if="singleResult.sensitiveWords">敏感词: {{ singleResult.sensitiveWords.join(', ') }}</p>
                <p v-if="singleResult.message">{{ singleResult.message }}</p>
              </div>
            </el-tab-pane>
            
            <el-tab-pane label="批量检查" name="batch">
              <el-form :model="batchForm" label-width="120px" style="max-width: 500px">
                <el-form-item label="笔记ID列表">
                  <el-input
                    v-model="batchForm.noteIds"
                    type="textarea"
                    :rows="5"
                    placeholder="每行一个ID，或使用逗号分隔"
                  />
                </el-form-item>
                <el-form-item>
                  <el-button type="primary" :loading="batchLoading" @click="handleBatchCheck">批量检查</el-button>
                </el-form-item>
              </el-form>
              <div v-if="batchResults.length > 0" class="result-box">
                <h4>检查结果:</h4>
                <el-table :data="batchResults" border>
                  <el-table-column prop="noteMeta.noteId" label="笔记ID" />
                  <el-table-column prop="status" label="状态" />
                  <el-table-column prop="sensitiveWords" label="敏感词">
                    <template #default="{ row }">
                      {{ row.sensitiveWords?.join(', ') || '-' }}
                    </template>
                  </el-table-column>
                </el-table>
              </div>
            </el-tab-pane>
            
            <el-tab-pane label="文本检查" name="text">
              <el-form :model="textForm" label-width="100px" style="max-width: 500px">
                <el-form-item label="文本内容">
                  <el-input
                    v-model="textForm.text"
                    type="textarea"
                    :rows="5"
                    placeholder="输入要检查的文本"
                  />
                </el-form-item>
                <el-form-item>
                  <el-button type="primary" @click="handleTextCheck">检查</el-button>
                </el-form-item>
              </el-form>
              <div v-if="textResult" class="result-box">
                <h4>检查结果:</h4>
                <p>状态: {{ textResult.status }}</p>
                <p v-if="textResult.sensitiveWords">敏感词: {{ textResult.sensitiveWords.join(', ') }}</p>
                <p v-if="textResult.message">{{ textResult.message }}</p>
              </div>
            </el-tab-pane>
          </el-tabs>
        </el-card>
      </el-tab-pane>
    </el-tabs>
    
    <!-- 审核对话框 -->
    <el-dialog v-model="reviewDialogVisible" title="审核笔记" width="500px">
      <el-form :model="reviewForm" label-width="100px">
        <el-form-item label="操作">
          <el-radio-group v-model="reviewForm.action">
            <el-radio label="IGNORE">通过</el-radio>
            <el-radio label="BAN">删除</el-radio>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="备注">
          <el-input
            v-model="reviewForm.comment"
            type="textarea"
            :rows="3"
            placeholder="请输入审核备注"
          />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="reviewDialogVisible = false">取消</el-button>
        <el-button type="primary" @click="handleReview">确定</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { ElMessage } from 'element-plus'
import AdminTable from '@/components/table/AdminTable.vue'
import { sensitiveSchema } from '@/schemas/sensitive.schema'
import {
  getPendingModerations,
  handleModeration,
  checkNote,
  batchCheckNotes,
  checkText,
  type NoteModerationDO,
  type SensitiveCheckResult
} from '@/api/sensitive.api'
import { useTable } from '@/hooks/useTable'

const activeTab = ref('pending')
const toolTab = ref('single')

const { loading: pendingLoading, data: pendingData, loadData: loadPending } = useTable<NoteModerationDO>(() => {
  return getPendingModerations()
})

const reviewDialogVisible = ref(false)
const currentReviewId = ref(0)
const reviewForm = ref({
  action: 'IGNORE',
  comment: ''
})

const singleForm = ref({ noteId: 0 })
const singleResult = ref<SensitiveCheckResult | null>(null)

const batchForm = ref({ noteIds: '' })
const batchLoading = ref(false)
const batchResults = ref<SensitiveCheckResult[]>([])

const textForm = ref({ text: '' })
const textResult = ref<SensitiveCheckResult | null>(null)

const handlePendingAction = (action: string, row: NoteModerationDO) => {
  if (action === 'review') {
    currentReviewId.value = row.id
    reviewForm.value = { action: 'IGNORE', comment: '' }
    reviewDialogVisible.value = true
  }
}

const handleReview = async () => {
  try {
    await handleModeration(currentReviewId.value, {
      action: reviewForm.value.action as 'BAN' | 'IGNORE',
      comment: reviewForm.value.comment
    })
    ElMessage.success('审核完成')
    reviewDialogVisible.value = false
    loadPending()
  } catch (error) {
    console.error('审核失败:', error)
  }
}

const handleSingleCheck = async () => {
  if (!singleForm.value.noteId) {
    ElMessage.warning('请输入笔记ID')
    return
  }
  try {
    const result = await checkNote(singleForm.value.noteId, true, false)
    singleResult.value = result
  } catch (error) {
    console.error('检查失败:', error)
  }
}

const handleBatchCheck = async () => {
  if (!batchForm.value.noteIds.trim()) {
    ElMessage.warning('请输入笔记ID列表')
    return
  }
  
  const ids = batchForm.value.noteIds
    .split(/[,\n]/)
    .map(id => parseInt(id.trim()))
    .filter(id => !isNaN(id))
  
  if (ids.length === 0) {
    ElMessage.warning('请输入有效的笔记ID')
    return
  }
  
  batchLoading.value = true
  try {
    const results = await batchCheckNotes({
      noteIds: ids,
      full: true,
      concurrency: 3
    }, false)
    batchResults.value = results
  } catch (error) {
    console.error('批量检查失败:', error)
  } finally {
    batchLoading.value = false
  }
}

const handleTextCheck = async () => {
  if (!textForm.value.text.trim()) {
    ElMessage.warning('请输入文本内容')
    return
  }
  try {
    const result = await checkText({ text: textForm.value.text })
    textResult.value = result
  } catch (error) {
    console.error('文本检查失败:', error)
  }
}

onMounted(() => {
  loadPending()
})
</script>

<style scoped>
.sensitive-page {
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

.sensitive-tabs :deep(.el-tabs__header) {
  margin-bottom: 16px;
}

.sensitive-tabs :deep(.el-tabs__item) {
  font-weight: 500;
  font-size: 15px;
}

.sensitive-tabs :deep(.el-tabs__item.is-active) {
  color: #3b82f6;
  font-weight: 600;
}

.sensitive-tabs :deep(.el-tabs__active-bar) {
  background: linear-gradient(135deg, #1e3a8a 0%, #3b82f6 100%);
}

.result-box {
  margin-top: 16px;
  padding: 16px;
  background: linear-gradient(135deg, #f5f7fa 0%, #ffffff 100%);
  border-radius: 8px;
  border: 1px solid #f0f0f0;
}

.result-box h4 {
  margin-top: 0;
  margin-bottom: 16px;
  font-size: 16px;
  font-weight: 600;
  color: #1a1d29;
}

.result-box p {
  margin: 8px 0;
  color: #606266;
  line-height: 1.6;
}
</style>

