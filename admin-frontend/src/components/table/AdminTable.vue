<template>
  <div class="admin-table">
    <el-table
      :data="data"
      v-loading="loading"
      stripe
      border
      style="width: 100%"
    >
      <el-table-column
        v-for="col in columns"
        :key="col.prop"
        :prop="col.prop"
        :label="col.label"
        :width="col.width"
        :min-width="col.minWidth"
        :show-overflow-tooltip="col.showOverflowTooltip"
      >
        <template #default="{ row }">
          <span v-if="col.formatter">{{ col.formatter(row) }}</span>
          <span v-else>{{ row[col.prop] }}</span>
        </template>
      </el-table-column>
      
      <el-table-column label="操作" width="200" fixed="right" v-if="actions.length > 0">
        <template #default="{ row }">
          <el-button
            v-for="action in actions"
            :key="action.action"
            :type="action.danger ? 'danger' : 'primary'"
            :size="'small'"
            @click="handleAction(action.action, row)"
            v-permission="action.permission"
          >
            {{ action.label }}
          </el-button>
        </template>
      </el-table-column>
    </el-table>
  </div>
</template>

<script setup lang="ts">
import { defineProps, defineEmits } from 'vue'

interface Column {
  prop: string
  label: string
  width?: number | string
  minWidth?: number | string
  showOverflowTooltip?: boolean
  formatter?: (row: any) => string
}

interface Action {
  label: string
  action: string
  danger?: boolean
  permission?: string
}

const props = defineProps<{
  data: any[]
  columns: Column[]
  actions: Action[]
  loading?: boolean
}>()

const emit = defineEmits<{
  (e: 'action', action: string, row: any): void
}>()

const handleAction = (action: string, row: any) => {
  emit('action', action, row)
}
</script>

<style scoped>
.admin-table {
  background-color: #fff;
  padding: 0;
  border-radius: 0;
  box-shadow: none;
  border: none;
}

.admin-table :deep(.el-table) {
  border-radius: 0;
  overflow: hidden;
}

.admin-table :deep(.el-table__header) {
  background-color: #fafafa;
}

.admin-table :deep(.el-table th) {
  background-color: #fafafa;
  color: #606266;
  font-weight: 600;
  border-bottom: 2px solid #f0f0f0;
}

.admin-table :deep(.el-table td) {
  border-bottom: 1px solid #f5f7fa;
}

.admin-table :deep(.el-table__row:hover) {
  background-color: #f5f7fa;
}

.admin-table :deep(.el-button) {
  border-radius: 6px;
  font-weight: 500;
}

.admin-table :deep(.el-button--small) {
  padding: 8px 16px;
}
</style>

