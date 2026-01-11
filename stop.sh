#!/bin/bash

# 项目停止脚本

set -e

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# 停止后端
stop_backend() {
    print_info "停止后端服务..."
    
    # 通过 PID 文件停止
    if [ -f .backend.pid ]; then
        BACKEND_PID=$(cat .backend.pid)
        if ps -p $BACKEND_PID > /dev/null 2>&1; then
            kill $BACKEND_PID 2>/dev/null || true
            print_info "后端已停止 (PID: $BACKEND_PID)"
        fi
        rm -f .backend.pid
    fi
    
    # 通过端口停止
    if lsof -Pi :8080 -sTCP:LISTEN -t >/dev/null 2>&1; then
        PID=$(lsof -Pi :8080 -sTCP:LISTEN -t)
        kill $PID 2>/dev/null || true
        print_info "已停止占用 8080 端口的进程 (PID: $PID)"
    fi
}

# 停止前端
stop_frontend() {
    print_info "停止前端服务..."
    
    # 通过 PID 文件停止
    if [ -f .frontend.pid ]; then
        FRONTEND_PID=$(cat .frontend.pid)
        if ps -p $FRONTEND_PID > /dev/null 2>&1; then
            kill $FRONTEND_PID 2>/dev/null || true
            print_info "前端已停止 (PID: $FRONTEND_PID)"
        fi
        rm -f .frontend.pid
    fi
    
    # 通过端口停止
    if lsof -Pi :3000 -sTCP:LISTEN -t >/dev/null 2>&1; then
        PID=$(lsof -Pi :3000 -sTCP:LISTEN -t)
        kill $PID 2>/dev/null || true
        print_info "已停止占用 3000 端口的进程 (PID: $PID)"
    fi
}

# 主函数
main() {
    echo "=========================================="
    echo "  项目停止脚本"
    echo "=========================================="
    echo ""
    
    stop_backend
    stop_frontend
    
    echo ""
    print_info "所有服务已停止"
}

main

