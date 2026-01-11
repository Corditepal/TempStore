#!/bin/bash

# 项目启动脚本 - 同时启动前端和后端

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 打印函数
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查端口是否被占用
check_port() {
    local port=$1
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# 检查依赖服务
check_dependencies() {
    print_info "检查依赖服务..."
    
    local services_ok=true
    
    if ! check_port 3306; then
        print_warning "MySQL (3306) 未运行"
        services_ok=false
    fi
    
    if ! check_port 6379; then
        print_warning "Redis (6379) 未运行"
        services_ok=false
    fi
    
    if ! check_port 5672; then
        print_warning "RabbitMQ (5672) 未运行"
        services_ok=false
    fi
    
    if ! check_port 27017; then
        print_warning "MongoDB (27017) 未运行"
        services_ok=false
    fi
    
    if ! check_port 9000; then
        print_warning "MinIO (9000) 未运行"
        services_ok=false
    fi
    
    if ! check_port 9200; then
        print_warning "Elasticsearch (9200) 未运行"
        services_ok=false
    fi
    
    if [ "$services_ok" = false ]; then
        print_warning "部分依赖服务未运行，可能影响后端启动"
        print_info "运行 ./_setup/setup.sh 来启动所有依赖服务"
        read -p "是否继续启动？(y/n) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    else
        print_info "所有依赖服务运行正常"
    fi
}

# 启动后端
start_backend() {
    print_info "启动后端服务..."
    
    if check_port 8080; then
        print_warning "端口 8080 已被占用，后端可能已在运行"
        return 0
    fi
    
    cd "$(dirname "$0")"
    
    # 检查 Gradle wrapper
    if [ ! -f "./gradlew" ]; then
        print_error "未找到 gradlew，请确保在项目根目录运行此脚本"
        exit 1
    fi
    
    # 启动后端（后台运行）
    print_info "正在启动后端，请稍候..."
    ./gradlew bootRun > backend.log 2>&1 &
    BACKEND_PID=$!
    echo $BACKEND_PID > .backend.pid
    
    # 等待后端启动
    print_info "等待后端启动..."
    local max_attempts=30
    local attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if check_port 8080; then
            print_info "后端启动成功！(PID: $BACKEND_PID)"
            return 0
        fi
        sleep 2
        attempt=$((attempt + 1))
    done
    
    print_error "后端启动超时，请查看 backend.log 检查错误"
    return 1
}

# 启动前端
start_frontend() {
    print_info "启动前端服务..."
    
    if check_port 3000; then
        print_warning "端口 3000 已被占用，前端可能已在运行"
        return 0
    fi
    
    cd "$(dirname "$0")/admin-frontend"
    
    # 检查 node_modules
    if [ ! -d "node_modules" ]; then
        print_info "首次运行，正在安装前端依赖..."
        npm install
    fi
    
    # 启动前端（后台运行）
    print_info "正在启动前端..."
    npm run dev > ../frontend.log 2>&1 &
    FRONTEND_PID=$!
    echo $FRONTEND_PID > ../.frontend.pid
    
    # 等待前端启动
    sleep 3
    
    if check_port 3000; then
        print_info "前端启动成功！(PID: $FRONTEND_PID)"
        return 0
    else
        print_warning "前端可能还在启动中，请查看 frontend.log"
        return 0
    fi
}

# 清理函数
cleanup() {
    print_info "正在停止服务..."
    
    if [ -f .backend.pid ]; then
        BACKEND_PID=$(cat .backend.pid)
        if ps -p $BACKEND_PID > /dev/null 2>&1; then
            kill $BACKEND_PID 2>/dev/null || true
            print_info "后端已停止 (PID: $BACKEND_PID)"
        fi
        rm -f .backend.pid
    fi
    
    if [ -f .frontend.pid ]; then
        FRONTEND_PID=$(cat .frontend.pid)
        if ps -p $FRONTEND_PID > /dev/null 2>&1; then
            kill $FRONTEND_PID 2>/dev/null || true
            print_info "前端已停止 (PID: $FRONTEND_PID)"
        fi
        rm -f .frontend.pid
    fi
}

# 信号处理
trap cleanup EXIT INT TERM

# 主函数
main() {
    echo "=========================================="
    echo "  项目启动脚本"
    echo "=========================================="
    echo ""
    
    # 检查依赖服务
    check_dependencies
    
    echo ""
    
    # 启动后端
    start_backend
    
    echo ""
    
    # 启动前端
    start_frontend
    
    echo ""
    echo "=========================================="
    print_info "启动完成！"
    echo "=========================================="
    echo ""
    print_info "后端 API: http://localhost:8080"
    print_info "Swagger UI: http://localhost:8080/swagger-ui.html"
    print_info "前端管理后台: http://localhost:3000"
    echo ""
    print_info "按 Ctrl+C 停止所有服务"
    echo ""
    
    # 等待用户中断
    wait
}

# 运行主函数
main

