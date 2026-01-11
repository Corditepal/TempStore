# 管理员后台前端

基于 Vue 3 + TypeScript + Element Plus 的管理后台系统。

## 技术栈

- **Vue 3** - 渐进式 JavaScript 框架
- **TypeScript** - 类型安全的 JavaScript
- **Vite** - 下一代前端构建工具
- **Vue Router** - 官方路由管理器
- **Pinia** - 状态管理
- **Element Plus** - Vue 3 组件库
- **Axios** - HTTP 客户端

## 功能模块

- ✅ 管理员登录认证
- ✅ 用户管理（查询、编辑、删除）
- ✅ 笔记管理（查询、筛选、分页、删除）
- ✅ 评论管理（查询、筛选、分页、删除）
- ✅ 搜索功能（Elasticsearch 全文搜索）
- ✅ 敏感词审核（待审核列表、审核操作）
- ✅ 敏感词检查工具（单个、批量、文本检查）

## 项目结构

```
admin-frontend/
├── src/
│   ├── api/              # API 封装
│   ├── app/              # 应用启动
│   ├── components/       # 公共组件
│   ├── hooks/            # 组合式函数
│   ├── router/           # 路由配置
│   ├── schemas/          # Schema 定义
│   ├── stores/           # Pinia 状态管理
│   ├── utils/            # 工具函数
│   └── views/            # 页面组件
├── package.json
└── vite.config.ts
```

## 快速开始

### 安装依赖

```bash
npm install
```

### 开发

```bash
npm run dev
```

访问 http://localhost:3000

### 构建

```bash
npm run build
```

## 配置

### API 地址

默认代理到 `http://localhost:8080`，可在 `vite.config.ts` 中修改。

### 权限控制

所有管理员 API 需要 Bearer Token 认证，路由守卫会自动验证管理员权限。

## 开发说明

### Schema 驱动

使用 Schema 定义表格列和操作，实现高度可复用的表格组件。

### Hooks 复用

提供多个组合式函数：
- `useAuth` - 认证相关
- `useTable` - 表格数据加载
- `usePagination` - 分页处理
- `useConfirm` - 确认对话框
- `usePermission` - 权限检查
- `useBatchTask` - 批量任务处理

### 权限指令

使用 `v-permission` 指令控制按钮/组件的显示：

```vue
<el-button v-permission="'USER_EDIT'">编辑</el-button>
```

