# Login API - 笔记管理与分享平台后端

基于 Spring Boot 3.5.1 的笔记管理与分享平台后端 API 系统。

## 🚀 快速开始

### 1. 环境配置

项目提供了自动化配置脚本，位于 `_setup` 文件夹中：

```bash
# 运行完整环境检查脚本
./_setup/setup.sh

# 或快速检查服务状态
./_setup/quick-check.sh

# 一键关闭所有环境依赖
./_setup/shutdown.sh
```

### 2. 启动项目

#### 方式一：一键启动（推荐）

```bash
# 启动项目（同时启动前端和后端）
./start.sh

# 停止项目
./stop.sh
```

#### 方式二：分别启动

**启动后端：**
```bash
./gradlew bootRun
```

**启动前端：**
```bash
cd admin-frontend
npm install  # 首次运行需要安装依赖
npm run dev
```

### 3. 访问应用

**后端 API 文档：**
- Swagger UI: http://localhost:8080/swagger-ui.html

**前端管理后台：**
- 管理后台: http://localhost:3000

> 📖 详细启动说明请查看：[项目启动指南.md](项目启动指南.md)

## 📚 详细文档

完整的启动指南和配置说明请查看：
- [`_setup/启动指南.md`](_setup/启动指南.md) - 详细的启动和配置指南

## 🛠️ 技术栈

- **框架**: Spring Boot 3.5.1
- **数据库**: MySQL, MongoDB, Redis
- **消息队列**: RabbitMQ
- **搜索引擎**: Elasticsearch
- **对象存储**: MinIO
- **认证**: JWT + Spring Security
- **文档**: OpenAPI/Swagger

## 📁 项目结构

```
Login_api/
├── _setup/              # 配置脚本和启动指南
│   ├── setup.sh        # 完整环境配置脚本
│   ├── quick-check.sh  # 快速检查脚本
│   ├── shutdown.sh     # 一键关闭所有服务
│   └── 启动指南.md     # 详细启动指南
├── src/                # 源代码
└── build.gradle        # 项目配置
```

## 🔧 端口说明

### 应用端口
- **后端 API**: 8080（Spring Boot 应用默认端口）

### 依赖服务端口
在启动前，确保以下服务已运行：

- MySQL (3306)
- Redis (6379)
- RabbitMQ (5672)
- MongoDB (27017)
- MinIO (9000)
- Elasticsearch (9200)

详细配置请参考 [`_setup/启动指南.md`](_setup/启动指南.md)

## 📝 主要功能

- ✅ 用户认证与授权（JWT）
- ✅ 笔记管理系统（空间/笔记本/笔记）
- ✅ 内容审核与敏感词过滤
- ✅ 全文搜索（Elasticsearch）
- ✅ 文件存储与管理（MinIO）
- ✅ 评论系统
- ✅ 标签管理
- ✅ 管理后台

## 📞 需要帮助？

查看详细文档：`_setup/启动指南.md`

