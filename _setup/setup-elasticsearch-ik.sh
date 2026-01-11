#!/bin/bash

# ============================================
# Elasticsearch IK 插件安装脚本
# ============================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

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

print_section "Elasticsearch IK 插件安装"

# 检查 Docker 是否运行
if ! docker info >/dev/null 2>&1; then
    print_error "Docker daemon 未运行，请先启动 Docker Desktop"
    exit 1
fi

# 检查 Elasticsearch 容器是否存在，如果不存在则创建
if ! docker ps -a --format '{{.Names}}' | grep -q "^elasticsearch$"; then
    print_info "Elasticsearch 容器不存在，正在创建..."
    docker run -d --name elasticsearch \
        -p 9200:9200 -p 9300:9300 \
        -e "discovery.type=single-node" \
        -e "xpack.security.enabled=false" \
        -e "ES_JAVA_OPTS=-Xms512m -Xmx512m" \
        docker.elastic.co/elasticsearch/elasticsearch:8.18.1
    print_info "等待 Elasticsearch 启动..."
    sleep 10
fi

# 检查容器是否运行
if ! docker ps --format '{{.Names}}' | grep -q "^elasticsearch$"; then
    print_info "启动 Elasticsearch 容器..."
    docker start elasticsearch
    sleep 5
fi

print_info "尝试安装 IK 插件..."

# 尝试多个版本的 IK 插件
IK_VERSIONS=(
    "8.18.0"
    "8.17.0"
    "8.16.0"
    "8.15.0"
)

INSTALLED=false

for version in "${IK_VERSIONS[@]}"; do
    print_info "尝试安装 IK 插件版本: $version"
    
    if docker exec elasticsearch bin/elasticsearch-plugin install --batch \
        "https://github.com/infinilabs/analysis-ik/releases/download/v${version}/elasticsearch-analysis-ik-${version}.zip" 2>&1 | grep -q "installed"; then
        print_success "IK 插件安装成功 (版本: $version)"
        INSTALLED=true
        break
    else
        print_warning "版本 $version 安装失败，尝试下一个版本..."
    fi
done

if [ "$INSTALLED" = false ]; then
    print_error "所有版本的 IK 插件安装都失败了"
    print_info "尝试手动下载安装..."
    
    # 手动下载并安装
    print_info "下载 IK 插件..."
    docker exec elasticsearch bash -c "cd /tmp && curl -L -o ik.zip https://github.com/infinilabs/analysis-ik/releases/download/v8.18.0/elasticsearch-analysis-ik-8.18.0.zip || curl -L -o ik.zip https://github.com/infinilabs/analysis-ik/releases/download/v8.17.0/elasticsearch-analysis-ik-8.17.0.zip"
    
    if docker exec elasticsearch test -f /tmp/ik.zip; then
        print_info "从本地文件安装..."
        if docker exec elasticsearch bin/elasticsearch-plugin install --batch file:///tmp/ik.zip; then
            print_success "IK 插件安装成功"
            INSTALLED=true
        fi
        docker exec elasticsearch rm -f /tmp/ik.zip
    fi
fi

if [ "$INSTALLED" = false ]; then
    print_error "IK 插件安装失败"
    print_warning "建议方案："
    echo "  1. 使用自定义 Dockerfile 构建镜像（见 _setup/Dockerfile.elasticsearch）"
    echo "  2. 或者修改代码使用标准分析器（standard 或 simple）"
    exit 1
fi

print_section "重启 Elasticsearch"

print_info "重启容器以加载插件..."
docker restart elasticsearch

print_info "等待 Elasticsearch 启动..."
sleep 10

# 验证插件是否安装
if docker exec elasticsearch bin/elasticsearch-plugin list | grep -q "analysis-ik"; then
    print_success "IK 插件已成功安装并加载"
    
    # 验证 Elasticsearch 是否正常运行
    if curl -s http://localhost:9200 >/dev/null 2>&1; then
        print_success "Elasticsearch 运行正常"
        print_info "现在可以重新启动项目了: ./gradlew bootRun"
    else
        print_warning "Elasticsearch 可能还在启动中，请稍等片刻"
    fi
else
    print_warning "插件可能未正确加载，请检查容器日志: docker logs elasticsearch"
fi

print_section "完成"

