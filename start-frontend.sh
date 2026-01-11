#!/bin/bash

# 前端启动脚本
# 用于启动用户前端和管理后台前端

set -e

# 颜色定义
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}前端启动脚本${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# 检查参数
FRONTEND_TYPE=${1:-user}

if [ "$FRONTEND_TYPE" = "user" ]; then
    echo -e "${GREEN}启动用户前端 (Login_ui)...${NC}"
    cd Login_ui
    
    # 检查依赖是否安装
    if [ ! -d "node_modules" ]; then
        echo -e "${YELLOW}正在安装依赖...${NC}"
        npm install
    fi
    
    echo -e "${GREEN}启动开发服务器...${NC}"
    npm run serve
    
elif [ "$FRONTEND_TYPE" = "admin" ]; then
    echo -e "${GREEN}启动管理后台前端 (admin-frontend)...${NC}"
    cd admin-frontend
    
    # 检查是否有 package.json
    if [ ! -f "package.json" ]; then
        echo -e "${YELLOW}创建 package.json...${NC}"
        cat > package.json << 'EOF'
{
  "name": "admin-frontend",
  "version": "1.0.0",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "vue": "^3.3.4",
    "vue-router": "^4.2.4",
    "pinia": "^2.1.7",
    "axios": "^1.6.0",
    "element-plus": "^2.4.4"
  },
  "devDependencies": {
    "@vitejs/plugin-vue": "^4.5.0",
    "vite": "^5.0.0",
    "typescript": "^5.2.2"
  }
}
EOF
    fi
    
    # 检查依赖是否安装
    if [ ! -d "node_modules" ]; then
        echo -e "${YELLOW}正在安装依赖...${NC}"
        npm install
    fi
    
    echo -e "${GREEN}启动开发服务器...${NC}"
    npm run dev
    
else
    echo -e "${YELLOW}用法: ./start-frontend.sh [user|admin]${NC}"
    echo -e "${YELLOW}  user  - 启动用户前端 (默认)${NC}"
    echo -e "${YELLOW}  admin - 启动管理后台前端${NC}"
    exit 1
fi

