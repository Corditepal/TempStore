#!/bin/bash

# ============================================
# 后端项目环境依赖一键关闭脚本
# 适用于 macOS/Linux
# ============================================

set -e  # 遇到错误时退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 函数：打印带颜色的消息
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[⚠]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_section() {
    echo ""
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}============================================${NC}"
}

# 函数：检查命令是否存在
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# 函数：检查端口是否被占用
check_port() {
    local port=$1
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# 函数：停止 MySQL
stop_mysql() {
    print_info "停止 MySQL..."
    
    if command_exists mysql; then
        if check_port 3306; then
            if command_exists brew; then
                brew services stop mysql 2>/dev/null && print_success "MySQL 已停止" || {
                    print_warning "使用 brew services 停止失败，尝试其他方式..."
                    sudo killall mysqld 2>/dev/null && print_success "MySQL 已停止" || print_warning "MySQL 可能未运行"
                }
            else
                sudo systemctl stop mysql 2>/dev/null && print_success "MySQL 已停止" || print_warning "MySQL 可能未运行"
            fi
        else
            print_warning "MySQL 未运行（端口 3306 未被占用）"
        fi
    else
        print_warning "MySQL 未安装，跳过"
    fi
}

# 函数：停止 Redis
stop_redis() {
    print_info "停止 Redis..."
    
    if command_exists redis-cli; then
        if check_port 6379; then
            if command_exists brew; then
                brew services stop redis 2>/dev/null && print_success "Redis 已停止" || {
                    print_warning "使用 brew services 停止失败，尝试其他方式..."
                    redis-cli shutdown 2>/dev/null && print_success "Redis 已停止" || print_warning "Redis 可能未运行"
                }
            else
                sudo systemctl stop redis 2>/dev/null && print_success "Redis 已停止" || print_warning "Redis 可能未运行"
            fi
        else
            print_warning "Redis 未运行（端口 6379 未被占用）"
        fi
    else
        print_warning "Redis 未安装，跳过"
    fi
}

# 函数：停止 RabbitMQ
stop_rabbitmq() {
    print_info "停止 RabbitMQ..."
    
    if command_exists rabbitmqctl; then
        if check_port 5672; then
            if command_exists brew; then
                brew services stop rabbitmq 2>/dev/null && print_success "RabbitMQ 已停止" || {
                    print_warning "使用 brew services 停止失败，尝试其他方式..."
                    rabbitmqctl stop 2>/dev/null && print_success "RabbitMQ 已停止" || print_warning "RabbitMQ 可能未运行"
                }
            else
                sudo systemctl stop rabbitmq-server 2>/dev/null && print_success "RabbitMQ 已停止" || print_warning "RabbitMQ 可能未运行"
            fi
        else
            print_warning "RabbitMQ 未运行（端口 5672 未被占用）"
        fi
    else
        print_warning "RabbitMQ 未安装，跳过"
    fi
}

# 函数：停止 MongoDB
stop_mongodb() {
    print_info "停止 MongoDB..."
    
    if command_exists mongosh || command_exists mongo; then
        if check_port 27017; then
            if command_exists brew; then
                brew services stop mongodb-community 2>/dev/null && print_success "MongoDB 已停止" || {
                    print_warning "使用 brew services 停止失败，尝试其他方式..."
                    mongosh --eval "db.shutdownServer()" admin 2>/dev/null && print_success "MongoDB 已停止" || print_warning "MongoDB 可能未运行"
                }
            else
                sudo systemctl stop mongod 2>/dev/null && print_success "MongoDB 已停止" || print_warning "MongoDB 可能未运行"
            fi
        else
            print_warning "MongoDB 未运行（端口 27017 未被占用）"
        fi
    else
        print_warning "MongoDB 未安装，跳过"
    fi
}

# 函数：停止 MinIO
stop_minio() {
    print_info "停止 MinIO..."
    
    if check_port 9000; then
        # 尝试通过进程名停止
        pkill -f "minio server" 2>/dev/null && print_success "MinIO 已停止" || {
            # 如果是通过 Docker 运行
            if command_exists docker && docker ps --format '{{.Names}}' 2>/dev/null | grep -q "minio"; then
                docker stop minio 2>/dev/null && print_success "MinIO Docker 容器已停止" || print_warning "MinIO 可能未运行"
            else
                print_warning "MinIO 可能未运行或无法自动停止"
                print_info "请手动停止 MinIO 进程"
            fi
        }
    else
        print_warning "MinIO 未运行（端口 9000 未被占用）"
    fi
}

# 函数：停止 Elasticsearch
stop_elasticsearch() {
    print_info "停止 Elasticsearch..."
    
    if check_port 9200; then
        # 优先检查是否是 Docker 容器
        if command_exists docker && docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^elasticsearch$"; then
            docker stop elasticsearch 2>/dev/null && print_success "Elasticsearch Docker 容器已停止" || print_warning "Elasticsearch 容器可能未运行"
        elif command_exists brew && brew services list 2>/dev/null | grep -q "elasticsearch"; then
            brew services stop elasticsearch-full 2>/dev/null && print_success "Elasticsearch 已停止" || print_warning "Elasticsearch 可能未运行"
        else
            # 尝试通过进程名停止
            pkill -f "elasticsearch" 2>/dev/null && print_success "Elasticsearch 已停止" || print_warning "Elasticsearch 可能未运行或无法自动停止"
        fi
    else
        print_warning "Elasticsearch 未运行（端口 9200 未被占用）"
    fi
}

# 函数：停止后端应用（占用 8080 端口的 Java 进程）
stop_backend_app() {
    print_info "停止后端应用（端口 8080）..."
    
    if check_port 8080; then
        # 查找占用 8080 端口的进程
        local pid=$(lsof -Pi :8080 -sTCP:LISTEN -t 2>/dev/null | head -1)
        
        if [ -n "$pid" ]; then
            print_info "找到进程 PID: $pid"
            
            # 首先尝试优雅关闭（SIGTERM）
            print_info "尝试优雅关闭进程..."
            kill -15 "$pid" 2>/dev/null || true
            
            # 等待最多 5 秒
            local count=0
            while [ $count -lt 5 ]; do
                if ! ps -p "$pid" >/dev/null 2>&1; then
                    print_success "后端应用已优雅关闭"
                    return 0
                fi
                sleep 1
                count=$((count + 1))
            done
            
            # 如果进程仍在运行，强制终止（SIGKILL）
            if ps -p "$pid" >/dev/null 2>&1; then
                print_warning "进程未响应，强制终止..."
                kill -9 "$pid" 2>/dev/null && print_success "后端应用已强制关闭" || {
                    print_error "无法终止进程 $pid"
                    print_info "请手动执行: kill -9 $pid"
                }
            fi
        else
            # 尝试通过进程名查找
            print_info "通过进程名查找 Java 应用..."
            local java_pids=$(pgrep -f "LoginApplication" 2>/dev/null || true)
            
            if [ -n "$java_pids" ]; then
                for java_pid in $java_pids; do
                    print_info "找到 Java 进程 PID: $java_pid"
                    kill -15 "$java_pid" 2>/dev/null || true
                    sleep 2
                    if ps -p "$java_pid" >/dev/null 2>&1; then
                        kill -9 "$java_pid" 2>/dev/null && print_success "Java 进程 $java_pid 已强制关闭" || print_warning "无法终止进程 $java_pid"
                    else
                        print_success "Java 进程 $java_pid 已关闭"
                    fi
                done
            else
                print_warning "未找到后端应用进程"
            fi
        fi
    else
        print_warning "后端应用未运行（端口 8080 未被占用）"
    fi
}

# 函数：停止 Docker Desktop（可选）
stop_docker() {
    print_info "检查 Docker 状态..."
    
    if command_exists docker; then
        if docker info >/dev/null 2>&1; then
            # 检查是否有运行中的容器
            running_containers=$(docker ps -q 2>/dev/null | wc -l | tr -d ' ')
            if [ "$running_containers" -gt 0 ]; then
                print_warning "检测到 $running_containers 个运行中的 Docker 容器"
                read -p "是否停止所有 Docker 容器并关闭 Docker Desktop? (y/n) " -n 1 -r
                echo
                if [[ $REPLY =~ ^[Yy]$ ]]; then
                    print_info "停止所有运行中的容器..."
                    docker stop $(docker ps -q) 2>/dev/null || true
                    print_info "关闭 Docker Desktop..."
                    osascript -e 'quit app "Docker"' 2>/dev/null && print_success "Docker Desktop 已关闭" || {
                        print_warning "无法通过 AppleScript 关闭，请手动关闭 Docker Desktop"
                    }
                else
                    print_info "保留 Docker 运行"
                fi
            else
                print_info "没有运行中的 Docker 容器"
                read -p "是否关闭 Docker Desktop? (y/n) " -n 1 -r
                echo
                if [[ $REPLY =~ ^[Yy]$ ]]; then
                    osascript -e 'quit app "Docker"' 2>/dev/null && print_success "Docker Desktop 已关闭" || {
                        print_warning "无法通过 AppleScript 关闭，请手动关闭 Docker Desktop"
                    }
                fi
            fi
        else
            print_warning "Docker daemon 未运行"
        fi
    else
        print_warning "Docker 未安装，跳过"
    fi
}

# 主函数
main() {
    print_section "后端项目环境依赖关闭脚本"
    
    echo ""
    print_warning "此脚本将停止以下服务:"
    echo "  - 后端应用 (端口 8080)"
    echo "  - MySQL (端口 3306)"
    echo "  - Redis (端口 6379)"
    echo "  - RabbitMQ (端口 5672)"
    echo "  - MongoDB (端口 27017)"
    echo "  - MinIO (端口 9000)"
    echo "  - Elasticsearch (端口 9200)"
    echo ""
    read -p "确认要继续吗? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "操作已取消"
        exit 0
    fi
    
    echo ""
    print_section "开始停止服务"
    
    # 停止后端应用（如果正在运行）
    stop_backend_app
    
    # 停止各个服务
    stop_mysql
    stop_redis
    stop_rabbitmq
    stop_mongodb
    stop_minio
    stop_elasticsearch
    
    echo ""
    print_section "Docker 管理（可选）"
    stop_docker
    
    echo ""
    print_section "关闭完成"
    
    echo ""
    print_info "所有服务已尝试停止"
    print_info "如需重新启动服务，运行: ./_setup/install-services.sh"
    echo ""
}

# 运行主函数
main

