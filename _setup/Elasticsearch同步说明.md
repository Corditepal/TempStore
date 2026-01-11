# Elasticsearch 同步说明

## 问题原因

在搜索页面搜索 "VUE" 显示"暂无搜索结果"的原因是：

**Elasticsearch 索引为空**。我们通过 SQL 直接插入的笔记数据没有同步到 Elasticsearch。

### 正常流程

正常情况下，通过后端 API 创建笔记时：
1. 笔记保存到 MySQL 数据库
2. 发布 `EsNoteEvent` 事件到 RabbitMQ
3. `NoteEsConsumer` 消费事件
4. 将笔记数据同步到 Elasticsearch

### 问题流程

我们通过 SQL 直接插入数据：
1. ✅ 笔记保存到 MySQL 数据库
2. ❌ 没有触发事件发布
3. ❌ Elasticsearch 中没有数据
4. ❌ 搜索无结果

---

## 解决方案

已创建同步脚本 `_setup/sync-notes-to-elasticsearch.py`，将数据库中的笔记同步到 Elasticsearch。

### 脚本功能

1. 从 MySQL 数据库读取所有笔记及其关联信息
2. 从本地文件读取内容摘要（或使用标题）
3. 构建 Elasticsearch 文档
4. 索引到 Elasticsearch

### 使用方法

```bash
# 确保已安装依赖
pip3 install pymysql requests

# 运行同步脚本
python3 _setup/sync-notes-to-elasticsearch.py
```

---

## 同步结果

### 成功同步的笔记

1. **笔记 ID 1**: Vue 3 组合式 API 入门指南
   - 标题包含 "Vue 3"
   - 内容摘要包含 "Vue 3"、"组合式 API" 等关键词

2. **笔记 ID 2**: Element Plus 组件使用技巧
   - 标题包含 "Element Plus"
   - 内容摘要包含相关技术内容

### 验证

```bash
# 检查索引中的文档数量
curl http://localhost:9200/notes/_count

# 搜索 "vue"
curl "http://localhost:9200/notes/_search?q=vue"
```

---

## 数据结构

### Elasticsearch 文档结构

```json
{
  "id": 1,
  "title": "Vue 3 组合式 API 入门指南",
  "contentSummary": "Vue 3 引入了组合式 API...",
  "tags": ["技术分享"],
  "authorName": "admin",
  "viewCount": 0,
  "likeCount": 0,
  "favoriteCount": 0,
  "commentCount": 0,
  "updatedAt": "2025-12-26T08:50:23"
}
```

### 搜索字段

- **title**: 标题（权重 2x）
- **contentSummary**: 内容摘要（权重 1x）
- 使用 IK 中文分词器（`ik_max_word` 索引，`ik_smart` 搜索）

---

## 注意事项

### 1. 日期格式

Elasticsearch 需要 ISO 8601 格式的日期：
- ✅ 正确: `2025-12-26T08:50:23`
- ❌ 错误: `2025-12-26 08:50:23`

### 2. 内容摘要

脚本从本地文件读取内容摘要。如果文件不存在，使用标题作为摘要。

### 3. 后续同步

如果以后通过 SQL 直接插入笔记，需要：
1. 运行同步脚本
2. 或通过后端 API 重新创建笔记
3. 或手动触发同步事件

---

## 测试搜索

### 1. 前端搜索

在前端搜索页面输入：
- "VUE" → 应该能找到 "Vue 3 组合式 API 入门指南"
- "Element" → 应该能找到 "Element Plus 组件使用技巧"
- "组合式" → 应该能找到相关笔记

### 2. API 测试

```bash
# 搜索笔记
curl -X POST http://localhost:8080/api/v1/search/notes \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{"keyword": "vue"}'
```

---

## 相关文件

- **同步脚本**: `_setup/sync-notes-to-elasticsearch.py`
- **Elasticsearch 实体**: `src/main/java/com/project/login/model/entity/NoteEntity.java`
- **搜索服务**: `src/main/java/com/project/login/service/search/SearchService.java`
- **ES 消费者**: `src/main/java/com/project/login/service/rabbitmq/consumer/NoteEsConsumer.java`

---

**同步时间**: 2025-12-26
**同步数量**: 2 条笔记
**状态**: ✅ 已完成

