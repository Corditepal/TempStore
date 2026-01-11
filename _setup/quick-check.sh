#!/bin/bash

# ============================================
# 快速环境检查脚本
# ============================================

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

check_port() {
    if lsof -Pi :$1 -sTCP:LISTEN -t >/dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} $2 (端口 $1)"
        return 0
    else
        echo -e "${RED}✗${NC} $2 (端口 $1) - 未运行"
        return 1
    fi
}

echo "快速环境检查..."
echo ""

check_port 3306 "MySQL"
check_port 6379 "Redis"
check_port 5672 "RabbitMQ"
check_port 27017 "MongoDB"
check_port 9000 "MinIO"
check_port 9200 "Elasticsearch"

echo ""
echo "检查完成！"

