<template>
  <div class="empty-state">
    <el-empty :description="description">
      <el-button v-if="showButton" type="primary" @click="$emit('action')">
        {{ buttonText }}
      </el-button>
    </el-empty>
  </div>
</template>

<script setup lang="ts">
defineProps<{
  description?: string
  showButton?: boolean
  buttonText?: string
}>()

defineEmits<{
  (e: 'action'): void
}>()
</script>

<style scoped>
.empty-state {
  padding: 40px;
  text-align: center;
}
</style>

