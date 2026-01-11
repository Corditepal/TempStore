# Safari 登录问题排查

## 问题描述

在 Safari 浏览器中访问 `localhost:3000` 时无法登录。

## 可能的原因

1. **localStorage 访问被阻止**
   - Safari 的隐私模式或设置可能阻止 localStorage
   - 某些 Safari 版本对 localStorage 有更严格的限制

2. **CORS 问题**
   - Safari 对 CORS 的处理可能更严格
   - 需要确保后端 CORS 配置正确

3. **路由守卫初始化问题**
   - 路由守卫可能在 token 恢复前就执行了
   - 需要确保初始化顺序正确

## 已修复的问题

### 1. localStorage 安全访问

在所有访问 localStorage 的地方添加了 try-catch：

```typescript
// 安全地获取 localStorage
try {
  initialToken = localStorage.getItem('admin_token') || ''
} catch (e) {
  console.warn('无法访问 localStorage:', e)
  initialToken = ''
}
```

### 2. 路由守卫初始化

在路由守卫中添加了初始化逻辑，确保在检查权限前先恢复用户信息。

### 3. 错误处理

改进了错误处理，即使 localStorage 失败也能继续使用（token 在内存中）。

## 排查步骤

### 1. 检查 Safari 设置

1. 打开 Safari 偏好设置
2. 检查"隐私"标签
3. 确保"阻止所有 Cookie"未启用
4. 如果启用了，改为"仅允许来自我访问的网站"

### 2. 检查控制台

1. 打开 Safari 开发者工具（偏好设置 > 高级 > 显示开发菜单）
2. 打开 Web 检查器
3. 查看控制台是否有错误信息

### 3. 检查网络请求

1. 在 Web 检查器中切换到"网络"标签
2. 尝试登录
3. 查看 `/api/v1/auth/login` 请求：
   - 状态码应该是 200
   - 响应应该包含 `token` 字段

### 4. 检查 localStorage

在 Safari 控制台运行：

```javascript
// 检查 localStorage 是否可用
try {
  localStorage.setItem('test', 'value')
  console.log('localStorage 可用')
  localStorage.removeItem('test')
} catch (e) {
  console.error('localStorage 被阻止:', e)
}
```

## 临时解决方案

如果 Safari 阻止了 localStorage，可以：

1. **使用 Session Storage**（会话期间有效）
2. **使用 Cookie**（需要后端支持）
3. **仅使用内存存储**（刷新页面后需要重新登录）

## 验证

修复后，在 Safari 中：
1. 清除浏览器缓存
2. 访问 `localhost:3000`
3. 尝试登录
4. 检查是否能正常跳转到 `/dashboard`

