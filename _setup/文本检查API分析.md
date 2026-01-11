# 文本检查 API 分析报告

## 概述

文本检查功能用于检查用户输入的纯文本是否包含敏感内容，使用 LLM（ModelScope API，Qwen2.5-7B-Instruct）进行内容安全审查。

---

## 1. 前端 API 调用

### 文件位置
`admin-frontend/src/api/sensitive.api.ts`

### API 定义
```typescript
export interface TextCheckRequest {
  text: string
}

export const checkText = (data: TextCheckRequest): Promise<SensitiveCheckResult> => {
  return request.post('/v1/admin/sensitive/check/text', data)
}
```

### 请求参数
- **URL**: `POST /api/v1/admin/sensitive/check/text`
- **请求体**:
  ```json
  {
    "text": "要检查的文本内容"
  }
  ```

### 前端使用
```typescript
// admin-frontend/src/views/Sensitive.vue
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
```

---

## 2. 后端 Controller

### 文件位置
`src/main/java/com/project/login/controller/admin/AdminSensitiveWordController.java`

### 接口定义
```java
@Operation(summary = "Check plain text")
@PostMapping("/check/text")
@Transactional(readOnly = true)
public ResponseEntity<StandardResponse<SensitiveCheckResult>> checkText(
    @RequestBody SensitiveTextCheckRequest req
) {
    SensitiveCheckResult r = sensitiveWordService.checkText(req.getText());
    return ResponseEntity.ok(StandardResponse.success(r));
}
```

### 请求类
```java
// src/main/java/com/project/login/model/request/sensitive/SensitiveTextCheckRequest.java
@Data
public class SensitiveTextCheckRequest {
    private String text;      // 要检查的文本
    private String language;   // 语言（可选，当前未使用）
}
```

**注意**：后端请求类包含 `language` 字段，但前端只发送 `text` 字段。

---

## 3. 后端 Service 实现

### 文件位置
`src/main/java/com/project/login/service/sensitive/SensitiveWordServiceImpl.java`

### 方法实现
```java
@Override
public SensitiveCheckResult checkText(String text) {
    return callLLM(text);
}
```

### 核心逻辑：`callLLM(String text)`

#### 3.1 LLM 调用配置
- **API 端点**: ModelScope API (`https://api-inference.modelscope.cn/v1`)
- **模型**: Qwen/Qwen2.5-7B-Instruct
- **超时设置**:
  - 连接超时: 5000ms
  - 读取超时: 15000ms
- **重试机制**: 最多 3 次，指数退避（1s, 2s, 4s）

#### 3.2 System Prompt
```
你是一名严格的内容安全审查助手。
任务: 审核用户文本是否包含以下违禁类别，仅在命中时返回命中项。
允许的类别键: profanity, violence, hate, sexual, politics, others。
明确要求: 
- 忽略纯技术/编程/拼写错误/库名/代码片段(如 import pandas as pd, pd.readcsv)，这些不属于违禁类别；
- 仅当出现辱骂/仇恨/色情/暴力/政治敏感等真实违规内容时返回 FLAGGED；
- 响应必须是纯JSON，无任何解释或代码围栏；
- JSON字段: status("SAFE"或"FLAGGED"), riskLevel(LOW/MEDIUM/HIGH), score(0-100数字), categories(数组), findings(数组，含 term, category, confidence(0-100), snippet, startOffset, endOffset)。
- 如果内容安全，返回: {"status":"SAFE","riskLevel":"LOW","score":0,"categories":[],"findings":[]}。
```

#### 3.3 请求参数
```json
{
  "model": "Qwen/Qwen2.5-7B-Instruct",
  "messages": [
    {
      "role": "system",
      "content": "系统提示词..."
    },
    {
      "role": "user",
      "content": "用户输入的文本"
    }
  ],
  "stream": false,
  "temperature": 0,
  "top_p": 1,
  "max_tokens": 512
}
```

#### 3.4 处理流程
1. **调用 LLM API**：发送请求到 ModelScope
2. **解析响应**：提取 LLM 返回的 JSON
3. **预处理**：检测明显的脏话（`detectProfanity`）
4. **结果合并**：
   - 如果 LLM 返回 "SAFE" 且没有脏话，返回安全结果
   - 否则解析 JSON，提取 `status`, `riskLevel`, `score`, `categories`, `findings`
5. **提取敏感词**：从 `findings` 中提取 `term` 字段，生成 `sensitiveWords` 数组

---

## 4. 响应数据结构

### 后端响应类
```java
// src/main/java/com/project/login/model/vo/SensitiveCheckResult.java
@Data
public class SensitiveCheckResult {
    private String status;              // "SAFE" 或 "FLAGGED"
    private String riskLevel;            // "LOW", "MEDIUM", "HIGH"
    private Double score;                // 0-100 的风险分数
    private List<String> categories;    // 违规类别数组
    private List<Finding> findings;     // 详细发现列表
    private NoteMeta noteMeta;           // 笔记元信息（文本检查时为 null）
    private String model;                // 使用的模型
    private String checkedAt;            // 检查时间
    private Long durationMs;             // 耗时（毫秒）
    private TokenUsage tokenUsage;       // Token 使用情况
    private String message;              // 错误消息（如果有）
    
    @Data
    public static class Finding {
        private String term;             // 敏感词
        private String category;         // 类别
        private Double confidence;       // 置信度 0-100
        private String snippet;          // 上下文片段
        private Integer startOffset;    // 起始位置
        private Integer endOffset;       // 结束位置
    }
    
    @Data
    public static class NoteMeta {
        private Long noteId;
        private String title;
    }
    
    @Data
    public static class TokenUsage {
        private Integer promptTokens;
        private Integer completionTokens;
        private Integer totalTokens;
    }
}
```

### 前端接口定义
```typescript
// admin-frontend/src/api/sensitive.api.ts
export interface SensitiveCheckResult {
  noteMeta: {
    noteId: number
    title?: string
  }
  status: string
  sensitiveWords?: string[]  // 从 findings 中提取的敏感词数组
  message?: string
}
```

**⚠️ 问题发现**：
- 后端返回的完整结构包含 `riskLevel`, `score`, `categories`, `findings` 等字段
- 前端接口定义不完整，缺少这些字段
- 前端显示逻辑只使用了 `status`, `sensitiveWords`, `message`

### 标准响应格式
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "status": "SAFE" | "FLAGGED",
    "riskLevel": "LOW" | "MEDIUM" | "HIGH",
    "score": 0.0,
    "categories": ["profanity", "violence"],
    "findings": [
      {
        "term": "敏感词",
        "category": "profanity",
        "confidence": 95.5,
        "snippet": "上下文片段",
        "startOffset": 10,
        "endOffset": 15
      }
    ],
    "noteMeta": null,
    "model": "modelscope:Qwen/Qwen2.5-7B-Instruct",
    "checkedAt": "2025-01-XX...",
    "durationMs": 1234,
    "tokenUsage": {
      "promptTokens": 100,
      "completionTokens": 50,
      "totalTokens": 150
    },
    "message": null
  }
}
```

---

## 5. 前端显示逻辑

### 文件位置
`admin-frontend/src/views/Sensitive.vue`

### 显示代码
```vue
<div v-if="textResult" class="result-box">
  <h4>检查结果:</h4>
  <p>状态: {{ textResult.status }}</p>
  <p v-if="textResult.sensitiveWords">敏感词: {{ textResult.sensitiveWords.join(', ') }}</p>
  <p v-if="textResult.message">{{ textResult.message }}</p>
</div>
```

### 当前显示内容
- ✅ 状态（`status`）
- ✅ 敏感词列表（`sensitiveWords`）
- ✅ 错误消息（`message`）

### 未显示的字段（后端有返回）
- ❌ 风险等级（`riskLevel`）
- ❌ 风险分数（`score`）
- ❌ 违规类别（`categories`）
- ❌ 详细发现（`findings`）
- ❌ 检查时间（`checkedAt`）
- ❌ 耗时（`durationMs`）

---

## 6. 问题与建议

### 6.1 前端接口定义不完整
**问题**：前端 `SensitiveCheckResult` 接口缺少多个字段

**建议**：更新前端接口定义，包含所有后端返回的字段：
```typescript
export interface SensitiveCheckResult {
  status: string
  riskLevel?: string
  score?: number
  categories?: string[]
  findings?: Array<{
    term: string
    category: string
    confidence: number
    snippet: string
    startOffset: number
    endOffset: number
  }>
  noteMeta?: {
    noteId: number
    title?: string
  }
  model?: string
  checkedAt?: string
  durationMs?: number
  tokenUsage?: {
    promptTokens: number
    completionTokens: number
    totalTokens: number
  }
  message?: string
  sensitiveWords?: string[]  // 从 findings 提取
}
```

### 6.2 前端显示信息不完整
**问题**：只显示了基本的状态和敏感词，缺少风险等级、分数等详细信息

**建议**：增强前端显示，展示更多有用信息：
- 风险等级和分数
- 违规类别
- 详细发现（包含上下文片段）
- 检查耗时

### 6.3 请求参数不一致
**问题**：后端 `SensitiveTextCheckRequest` 包含 `language` 字段，但前端未使用

**建议**：
- 如果不需要 `language` 字段，从后端请求类中移除
- 如果需要支持多语言，前端应添加语言选择器

---

## 7. 测试建议

### 7.1 正常情况测试
```json
// 请求
{
  "text": "这是一段正常的文本内容"
}

// 预期响应
{
  "code": 200,
  "data": {
    "status": "SAFE",
    "riskLevel": "LOW",
    "score": 0.0,
    "categories": [],
    "findings": []
  }
}
```

### 7.2 敏感内容测试
```json
// 请求
{
  "text": "包含敏感词的文本"
}

// 预期响应
{
  "code": 200,
  "data": {
    "status": "FLAGGED",
    "riskLevel": "HIGH",
    "score": 85.5,
    "categories": ["profanity"],
    "findings": [
      {
        "term": "敏感词",
        "category": "profanity",
        "confidence": 95.5,
        "snippet": "包含敏感词的文本",
        "startOffset": 2,
        "endOffset": 5
      }
    ]
  }
}
```

### 7.3 错误情况测试
- 空文本
- 超长文本（> 4000 字符）
- 网络超时
- API 调用失败

---

## 8. API 端点总结

| 项目 | 值 |
|------|-----|
| **URL** | `POST /api/v1/admin/sensitive/check/text` |
| **认证** | 需要 JWT Token（Bearer Token） |
| **请求体** | `{ "text": "string" }` |
| **响应格式** | `StandardResponse<SensitiveCheckResult>` |
| **超时** | 15 秒（读取超时） |
| **重试** | 最多 3 次，指数退避 |

---

## 9. 相关文件清单

### 前端
- `admin-frontend/src/api/sensitive.api.ts` - API 定义
- `admin-frontend/src/views/Sensitive.vue` - UI 组件

### 后端
- `src/main/java/com/project/login/controller/admin/AdminSensitiveWordController.java` - Controller
- `src/main/java/com/project/login/model/request/sensitive/SensitiveTextCheckRequest.java` - 请求类
- `src/main/java/com/project/login/model/vo/SensitiveCheckResult.java` - 响应类
- `src/main/java/com/project/login/service/sensitive/SensitiveWordService.java` - Service 接口
- `src/main/java/com/project/login/service/sensitive/SensitiveWordServiceImpl.java` - Service 实现

---

**生成时间**: 2025-01-XX
**分析范围**: 文本检查 API 的完整实现链路

