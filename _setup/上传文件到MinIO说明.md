# 上传文件到 MinIO 说明

## 概述

已成功将示例笔记的 Markdown 文件上传到 MinIO 对象存储，并更新了数据库中的 `filename` 字段。

---

## 上传结果

### 笔记 1: Vue 3 组合式 API 入门指南
- **笔记 ID**: 1
- **文件名**: `vue3-composition-api-guide.md`
- **MinIO 对象名**: `f4f99fbc-5783-491c-874f-3e8ea1223b0c_vue3-composition-api-guide.md`
- **状态**: ✅ 已上传并更新数据库

### 笔记 2: Element Plus 组件使用技巧
- **笔记 ID**: 2
- **文件名**: `element-plus-tips.md`
- **MinIO 对象名**: `b44767b2-ede4-4c4e-aaca-2bf8152dcf15_element-plus-tips.md`
- **状态**: ✅ 已上传并更新数据库

---

## 文件位置

### MinIO
- **Bucket**: `notesharing`
- **Endpoint**: `http://localhost:9000`
- **访问方式**: 通过后端 API 获取预签名 URL

### 本地文件
- `_setup/示例笔记内容/vue3-composition-api-guide.md`
- `_setup/示例笔记内容/element-plus-tips.md`

---

## 上传脚本

### 脚本位置
`_setup/upload-to-minio.py`

### 使用方法
```bash
# 确保已安装依赖
pip3 install pymysql minio

# 运行脚本
python3 _setup/upload-to-minio.py
```

### 脚本功能
1. 连接到 MinIO 服务器
2. 检查并创建 bucket（如果不存在）
3. 上传 Markdown 文件到 MinIO
4. 更新数据库中的 `filename` 字段

---

## 数据库状态

### 笔记表查询
```sql
SELECT 
    n.id,
    n.title,
    n.filename,
    nb.name AS notebook,
    ns.name AS space,
    u.username AS author
FROM notes n
JOIN notebooks nb ON n.notebook_id = nb.id
JOIN note_spaces ns ON nb.space_id = ns.id
JOIN users u ON ns.user_id = u.id
ORDER BY n.id;
```

### 当前数据
| ID | 标题 | 文件名 | 笔记本 | 空间 | 作者 |
|----|------|--------|--------|------|------|
| 1 | Vue 3 组合式 API 入门指南 | f4f99fbc-5783-491c-874f-3e8ea1223b0c_vue3-composition-api-guide.md | Vue 3 学习笔记 | 我的技术空间 | admin |
| 2 | Element Plus 组件使用技巧 | b44767b2-ede4-4c4e-aaca-2bf8152dcf15_element-plus-tips.md | Vue 3 学习笔记 | 我的技术空间 | admin |

---

## 前端显示

### API 端点
笔记文件可以通过以下 API 获取：

1. **获取文件 URL**:
   ```
   POST /api/v1/noting/notes/files/url
   Body: { "filename": "f4f99fbc-5783-491c-874f-3e8ea1223b0c_vue3-composition-api-guide.md" }
   ```

2. **下载文件**:
   通过文件 URL 直接下载或预览

### 前端集成
前端可以通过以下方式显示笔记内容：

1. 调用后端 API 获取文件 URL
2. 使用 `<iframe>` 或 `<embed>` 标签预览
3. 或者后端提供内容 API，直接返回文件内容

---

## 验证步骤

### 1. 检查 MinIO 中的文件
```bash
# 使用 MinIO 客户端（如果已安装）
mc ls local/notesharing/

# 或使用 curl（需要认证）
curl -X GET "http://localhost:9000/notesharing/f4f99fbc-5783-491c-874f-3e8ea1223b0c_vue3-composition-api-guide.md" \
  -H "Authorization: AWS minioadmin:minioadmin"
```

### 2. 检查数据库
```sql
SELECT id, title, filename FROM notes;
```

### 3. 测试后端 API
```bash
# 获取文件 URL
curl -X POST http://localhost:8080/api/v1/noting/notes/files/url \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{"filename": "f4f99fbc-5783-491c-874f-3e8ea1223b0c_vue3-composition-api-guide.md"}'
```

---

## 注意事项

1. **文件命名**: MinIO 中的对象名使用 UUID 前缀，避免文件名冲突
2. **内容类型**: 文件以 `text/markdown` 类型上传
3. **访问权限**: 文件通过预签名 URL 访问，默认有效期 7 天
4. **文件大小**: 当前文件较小，适合快速加载

---

## 后续操作

### 1. 在前端显示笔记内容
- 实现笔记详情页面
- 调用后端 API 获取文件内容或 URL
- 使用 Markdown 渲染器显示内容

### 2. 添加更多示例笔记
- 创建更多 Markdown 文件
- 运行上传脚本
- 或通过前端上传功能添加

### 3. 实现笔记预览功能
- 后端提供文件内容 API
- 前端使用 Markdown 编辑器/查看器
- 支持代码高亮、数学公式等

---

## 相关文件

- **上传脚本**: `_setup/upload-to-minio.py`
- **示例文件**: `_setup/示例笔记内容/`
- **数据库脚本**: `_setup/创建示例笔记.sql`
- **说明文档**: `_setup/示例笔记数据说明.md`

---

**上传时间**: 2025-12-26
**MinIO Bucket**: notesharing
**文件数量**: 2

