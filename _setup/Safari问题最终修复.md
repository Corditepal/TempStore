# Safari 问题最终修复

## 问题描述

Safari 中仍然出现：
1. Vue 警告：Invalid event arguments for "blur" and "focus"
2. 400 Bad Request 错误

## 修复内容

### 1. 表单验证规则优化

**修改前：**
```typescript
trigger: 'change'
```

**修改后：**
```typescript
trigger: ['change', 'blur']
```

这样可以兼容 Safari 的事件处理。

### 2. 表单配置优化

添加 `:validate-on-rule-change="false"` 避免不必要的验证。

### 3. 输入框优化

添加 `clearable` 属性，改善用户体验。

### 4. 错误处理增强

- 改进 400 错误的处理逻辑
- 支持多种错误格式（字符串、对象等）
- 添加更详细的输入验证

### 5. 调试日志

添加 `console.log` 用于调试（生产环境可移除）。

## Vue 警告说明

Vue 警告 `Invalid event arguments for event "blur"` 可能是 Element Plus 内部的问题，在 Safari 中更明显。这些警告通常不影响功能，但可以通过以下方式缓解：

1. 使用 `trigger: ['change', 'blur']` 而不是单独的 `'blur'`
2. 添加 `:validate-on-rule-change="false"`
3. 确保 Element Plus 版本是最新的

## 400 错误排查

如果仍然出现 400 错误，请检查：

1. **请求格式**：
   - 确保 `email` 或 `studentNumber` 至少有一个
   - 确保 `password` 不为空且长度 >= 6

2. **后端验证**：
   - 检查后端是否对请求格式有特殊要求
   - 查看后端日志中的具体错误信息

3. **网络请求**：
   - 在 Safari Web 检查器中查看 Network 标签
   - 检查请求体和响应体

## 测试步骤

1. 清除 Safari 缓存（Cmd+Option+E）
2. 强制刷新页面（Cmd+Shift+R）
3. 尝试登录：
   - 邮箱：`admin@example.com`
   - 密码：`password`
4. 查看控制台输出和网络请求

## 如果问题仍然存在

请提供：
1. Safari 控制台的完整错误信息
2. Network 标签中 `/api/v1/auth/login` 请求的详细信息
3. 后端日志中的错误信息（如果有）

