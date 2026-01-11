<template>
  <slot v-if="hasPermission" />
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { usePermission } from '@/hooks/usePermission'

const props = defineProps<{
  permission: string
}>()

const { checkPermission } = usePermission()

const hasPermission = computed(() => {
  return checkPermission(props.permission)
})
</script>

