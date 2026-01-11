<template>
  <div class="search-page">
    <div class="page-header">
      <h1 class="page-title">搜索笔记</h1>
      <p class="page-subtitle">使用 Elasticsearch 全文搜索功能</p>
    </div>
    
    <el-card class="search-card" shadow="never">
      <div class="search-header">
        <el-input
          v-model="keyword"
          placeholder="输入关键词搜索笔记"
          size="large"
          @keyup.enter="handleSearch"
          class="search-input"
        >
          <template #prefix>
            <el-icon><Search /></el-icon>
          </template>
          <template #append>
            <el-button type="primary" @click="handleSearch" :icon="Search">搜索</el-button>
          </template>
        </el-input>
      </div>
      
      <div v-loading="loading" class="search-results-container">
        <div v-if="results.length === 0 && !loading && keyword" class="empty-state">
          <el-empty description="暂无搜索结果" :image-size="120" />
        </div>
        
        <div v-else-if="results.length > 0" class="search-results">
          <div class="results-count">
            找到 <strong>{{ results.length }}</strong> 条结果
          </div>
          <el-card
            v-for="item in results"
            :key="item.id"
            class="result-card"
            shadow="hover"
          >
            <div class="result-title" v-html="highlightKeyword(item.title, keyword)"></div>
            <div class="result-summary" v-html="highlightKeyword(item.contentSummary, keyword)"></div>
            <div class="result-meta">
              <el-tag size="small" type="info">{{ item.authorName }}</el-tag>
              <el-tag
                v-for="tag in item.tags"
                :key="tag"
                size="small"
                type="success"
                style="margin-left: 8px"
              >
                {{ tag }}
              </el-tag>
              <span class="meta-item">👁 {{ item.viewCount }}</span>
              <span class="meta-item">👍 {{ item.likeCount }}</span>
              <span v-if="item.score" class="meta-item score">相关度: {{ (item.score * 100).toFixed(0) }}%</span>
            </div>
          </el-card>
        </div>
        
        <div v-else-if="!keyword" class="empty-state">
          <el-empty description="请输入关键词开始搜索" :image-size="120" />
        </div>
      </div>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { Search } from '@element-plus/icons-vue'
import { searchNotes, type NoteSearchVO } from '@/api/search.api'
import { highlightKeyword } from '@/utils/highlight'

const keyword = ref('')
const loading = ref(false)
const results = ref<NoteSearchVO[]>([])

const handleSearch = async () => {
  if (!keyword.value.trim()) {
    return
  }
  
  loading.value = true
  try {
    const result = await searchNotes({ keyword: keyword.value })
    // 调试：检查接收到的数据
    console.log('搜索返回的数据:', result)
    if (result && result.length > 0) {
      console.log('第一条结果的标题 (raw):', result[0].title)
      console.log('第一条结果的标题 (JSON):', JSON.stringify(result[0].title))
    }
    results.value = result
  } catch (error) {
    console.error('搜索失败:', error)
    results.value = []
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.search-page {
  padding: 0;
}

.page-header {
  margin-bottom: 16px;
}

.page-title {
  font-size: 22px;
  font-weight: 600;
  color: #1a1d29;
  margin: 0 0 6px 0;
  letter-spacing: -0.5px;
}

.page-subtitle {
  font-size: 13px;
  color: #909399;
  margin: 0;
}

.search-card {
  border-radius: 8px;
  border: 1px solid #f0f0f0;
  padding: 20px;
  box-shadow: 0 1px 4px rgba(0, 0, 0, 0.04);
}

.search-header {
  display: flex;
  justify-content: center;
  margin-bottom: 20px;
}

.search-input {
  max-width: 600px;
  width: 100%;
}

.search-input :deep(.el-input__wrapper) {
  border-radius: 8px 0 0 8px;
}

.search-input :deep(.el-input-group__append) {
  border-radius: 0 8px 8px 0;
}

.search-results-container {
  min-height: 200px;
}

.results-count {
  margin-bottom: 20px;
  color: #606266;
  font-size: 14px;
}

.results-count strong {
  color: #3b82f6;
  font-weight: 600;
}

.search-results {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.result-card {
  cursor: pointer;
  border-radius: 8px;
  transition: all 0.3s ease;
  border: 1px solid #f0f0f0;
}

.result-card :deep(.el-card__body) {
  padding: 16px 20px;
}

.result-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.12);
  border-color: #e4e7ed;
}

.result-title {
  font-size: 18px;
  font-weight: 600;
  margin-bottom: 12px;
  color: #1a1d29;
  line-height: 1.5;
}

.result-title :deep(mark) {
  background: linear-gradient(135deg, #ffd89b 0%, #19547b 100%);
  color: #1a1d29;
  padding: 2px 4px;
  border-radius: 4px;
  font-weight: 600;
}

.result-summary {
  color: #606266;
  margin-bottom: 16px;
  line-height: 1.8;
  font-size: 14px;
}

.result-summary :deep(mark) {
  background: linear-gradient(135deg, #ffd89b 0%, #19547b 100%);
  color: #1a1d29;
  padding: 2px 4px;
  border-radius: 4px;
  font-weight: 500;
}

.result-meta {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 12px;
  font-size: 13px;
  color: #909399;
}

.meta-item {
  display: inline-flex;
  align-items: center;
  gap: 4px;
}

.meta-item.score {
  color: #3b82f6;
  font-weight: 500;
}

.empty-state {
  padding: 60px 20px;
  text-align: center;
}
</style>

