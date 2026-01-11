#!/bin/bash
# 自动生成的服务安装脚本

set -e  # 遇到错误时退出

# 辅助函数：检查端口是否被占用
check_port() {
    local port=$1
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# 辅助函数：检查命令是否存在
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

echo "开始安装所需服务..."

# 检查是否安装了 Homebrew
if ! command -v brew >/dev/null 2>&1; then
    echo "请先安装 Homebrew: https://brew.sh"
    exit 1
fi

# 安装 MySQL
echo "=========================================="
echo "安装 MySQL..."
if ! brew list mysql &>/dev/null; then
    brew install mysql
else
    echo "MySQL 已安装，跳过"
fi
brew services start mysql || echo "MySQL 服务可能已在运行"

# 安装 Redis
echo "=========================================="
echo "安装 Redis..."
if ! brew list redis &>/dev/null; then
    brew install redis
else
    echo "Redis 已安装，跳过"
fi
brew services start redis || echo "Redis 服务可能已在运行"

# 安装 RabbitMQ
echo "=========================================="
echo "安装 RabbitMQ..."
if ! brew list rabbitmq &>/dev/null; then
    brew install rabbitmq
else
    echo "RabbitMQ 已安装，跳过"
fi
# 添加 RabbitMQ 到 PATH（如果需要）
if [ -f "/opt/homebrew/opt/rabbitmq/sbin/rabbitmq-server" ]; then
    export PATH="/opt/homebrew/opt/rabbitmq/sbin:$PATH"
fi
if [ -f "/usr/local/opt/rabbitmq/sbin/rabbitmq-server" ]; then
    export PATH="/usr/local/opt/rabbitmq/sbin:$PATH"
fi
brew services start rabbitmq || echo "RabbitMQ 服务可能已在运行"

# 等待 RabbitMQ 启动
echo "等待 RabbitMQ 启动（约 10 秒）..."
sleep 10

# 检查并创建 admin 用户
if command_exists rabbitmqctl; then
    echo "配置 RabbitMQ 用户..."
    if rabbitmqctl list_users 2>/dev/null | grep -q "^admin"; then
        echo "RabbitMQ 用户 'admin' 已存在"
    else
        echo "创建 RabbitMQ 用户 'admin'..."
        rabbitmqctl add_user admin admin 2>/dev/null || echo "用户可能已存在"
        rabbitmqctl set_user_tags admin administrator 2>/dev/null || true
        rabbitmqctl set_permissions -p / admin ".*" ".*" ".*" 2>/dev/null || true
        echo "RabbitMQ 用户 'admin' 配置完成"
    fi
else
    echo "警告: rabbitmqctl 命令不可用，无法自动配置用户"
    echo "请手动运行: rabbitmqctl add_user admin admin"
    echo "然后: rabbitmqctl set_user_tags admin administrator"
    echo "最后: rabbitmqctl set_permissions -p / admin \".*\" \".*\" \".*\""
fi

# 安装 MongoDB
echo "=========================================="
echo "安装 MongoDB..."
if ! brew list mongodb-community &>/dev/null; then
    brew tap mongodb/brew
    brew install mongodb-community
else
    echo "MongoDB 已安装，跳过"
fi
brew services start mongodb-community || echo "MongoDB 服务可能已在运行"

# 安装 MinIO
echo "=========================================="
echo "安装 MinIO..."
if ! brew list minio &>/dev/null; then
    brew install minio/stable/minio
else
    echo "MinIO 已安装，跳过"
fi

# 尝试启动 MinIO
if check_port 9000; then
    echo "MinIO 已在运行（端口 9000）"
else
    # 优先使用 Docker 方式启动
    if command_exists docker && docker info >/dev/null 2>&1; then
        echo "使用 Docker 启动 MinIO..."
        if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -q "^minio$"; then
            docker start minio 2>/dev/null && echo "MinIO Docker 容器已启动" || {
                echo "启动 MinIO 容器失败，尝试创建新容器..."
                docker run -d --name minio \
                    -p 9000:9000 -p 9001:9001 \
                    -e "MINIO_ROOT_USER=minioadmin" \
                    -e "MINIO_ROOT_PASSWORD=minioadmin" \
                    minio/minio server /data --console-address ":9001" && \
                    echo "MinIO Docker 容器已创建并启动" || echo "MinIO Docker 容器创建失败"
            }
        else
            echo "创建并启动 MinIO Docker 容器..."
            docker run -d --name minio \
                -p 9000:9000 -p 9001:9001 \
                -e "MINIO_ROOT_USER=minioadmin" \
                -e "MINIO_ROOT_PASSWORD=minioadmin" \
                minio/minio server /data --console-address ":9001" && \
                echo "MinIO Docker 容器已创建并启动" || echo "MinIO Docker 容器创建失败"
        fi
        echo "等待 MinIO 启动（约 5 秒）..."
        sleep 5
    else
        # 如果没有 Docker，尝试后台启动 MinIO
        echo "尝试后台启动 MinIO..."
        MINIO_DATA_DIR="$HOME/minio-data"
        mkdir -p "$MINIO_DATA_DIR" 2>/dev/null || true
        
        # 检查是否已有 MinIO 进程在运行
        if pgrep -f "minio server" >/dev/null 2>&1; then
            echo "MinIO 进程已在运行"
        else
            # 后台启动 MinIO
            nohup minio server "$MINIO_DATA_DIR" \
                --address ":9000" \
                --console-address ":9001" >/tmp/minio.log 2>&1 &
            
            if [ $? -eq 0 ]; then
                echo "MinIO 已在后台启动"
                echo "数据目录: $MINIO_DATA_DIR"
                echo "访问地址: http://localhost:9000"
                echo "控制台地址: http://localhost:9001"
                echo "默认用户名: minioadmin"
                echo "默认密码: minioadmin"
                echo "等待 MinIO 启动（约 5 秒）..."
                sleep 5
            else
                echo "MinIO 启动失败，请手动启动:"
                echo "  minio server ~/minio-data"
                echo "或使用 Docker:"
                echo "  docker run -d --name minio -p 9000:9000 -p 9001:9001 -e \"MINIO_ROOT_USER=minioadmin\" -e \"MINIO_ROOT_PASSWORD=minioadmin\" minio/minio server /data --console-address \":9001\""
            fi
        fi
    fi
fi

# 安装 Elasticsearch
echo "=========================================="
echo "安装 Elasticsearch..."
echo ""
echo "⚠️  注意: Homebrew 官方仓库中没有 Elasticsearch formula"
echo ""
echo "推荐方式 1: 使用 Docker（最简单）"
if command -v docker >/dev/null 2>&1; then
    echo "检测到 Docker 已安装"
    
    # 检查 Docker daemon 是否运行
    if ! docker info >/dev/null 2>&1; then
        echo "❌ Docker daemon 未运行，正在尝试启动 Docker Desktop..."
        
        # 尝试启动 Docker Desktop
        if [ -d "/Applications/Docker.app" ]; then
            open -a Docker
            echo "已启动 Docker Desktop，等待 Docker daemon 就绪..."
            
            # 等待 Docker daemon 启动（最多等待 60 秒）
            max_wait=60
            waited=0
            while [ $waited -lt $max_wait ]; do
                if docker info >/dev/null 2>&1; then
                    echo "✓ Docker daemon 已启动"
                    break
                fi
                sleep 2
                waited=$((waited + 2))
                echo -n "."
            done
            echo ""
            
            if ! docker info >/dev/null 2>&1; then
                echo "⚠️  Docker daemon 启动超时，请手动启动 Docker Desktop 后重试"
                echo "或者手动安装 Elasticsearch:"
                echo "  1. 访问: https://www.elastic.co/downloads/elasticsearch"
                echo "  2. 下载 macOS 版本 (tar.gz)"
                echo "  3. 解压: tar -xzf elasticsearch-8.18.1-darwin-x86_64.tar.gz"
                echo "  4. 运行: cd elasticsearch-8.18.1 && ./bin/elasticsearch"
            fi
        else
            echo "未找到 Docker Desktop 应用程序"
            echo "请手动安装 Docker Desktop: https://www.docker.com/products/docker-desktop"
            echo ""
            echo "或者手动安装 Elasticsearch:"
            echo "  1. 访问: https://www.elastic.co/downloads/elasticsearch"
            echo "  2. 下载 macOS 版本 (tar.gz)"
            echo "  3. 解压: tar -xzf elasticsearch-8.18.1-darwin-x86_64.tar.gz"
            echo "  4. 运行: cd elasticsearch-8.18.1 && ./bin/elasticsearch"
        fi
    fi
    
    # 如果 Docker daemon 现在可用，继续安装 Elasticsearch
    if docker info >/dev/null 2>&1; then
        echo "✓ Docker daemon 正在运行"
        if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -q "^elasticsearch$"; then
            echo "Elasticsearch 容器已存在，启动中..."
            docker start elasticsearch 2>/dev/null || echo "容器可能已在运行"
        else
            echo "创建并启动 Elasticsearch 容器..."
            docker run -d --name elasticsearch \
                -p 9200:9200 -p 9300:9300 \
                -e "discovery.type=single-node" \
                -e "xpack.security.enabled=false" \
                -e "ES_JAVA_OPTS=-Xms512m -Xmx512m" \
                docker.elastic.co/elasticsearch/elasticsearch:8.18.1
            echo "等待 Elasticsearch 启动（约 30 秒）..."
            sleep 10
            
            # 安装 IK 中文分词插件
            echo "安装 IK 中文分词插件..."
            docker exec elasticsearch bin/elasticsearch-plugin install --batch \
                https://release.infinilabs.com/analysis-ik/stable/elasticsearch-analysis-ik-8.18.1.zip
            
            if [ $? -eq 0 ]; then
                echo "IK 插件安装成功，重启 Elasticsearch..."
                docker restart elasticsearch
                echo "等待 Elasticsearch 重启（约 15 秒）..."
                sleep 15
            else
                echo "警告: IK 插件安装失败，但 Elasticsearch 仍可运行"
            fi
        fi
    fi
else
    echo "Docker 未安装，请先安装 Docker Desktop for Mac"
    echo "下载地址: https://www.docker.com/products/docker-desktop"
    echo ""
    echo "或者手动安装 Elasticsearch:"
    echo "  1. 访问: https://www.elastic.co/downloads/elasticsearch"
    echo "  2. 下载 macOS 版本 (tar.gz)"
    echo "  3. 解压: tar -xzf elasticsearch-8.18.1-darwin-x86_64.tar.gz"
    echo "  4. 运行: cd elasticsearch-8.18.1 && ./bin/elasticsearch"
fi

echo ""
echo "=========================================="
echo "所有服务安装完成！"
echo ""
echo "后续步骤:"
echo "1. 确保所有服务都已启动"
echo "2. 运行 ./_setup/setup.sh 检查服务状态"
echo "3. 配置 MinIO bucket: mc alias set local http://localhost:9000 minioadmin minioadmin"
echo "   然后创建 bucket: mc mb local/notesharing"
echo "4. 启动项目: ./gradlew bootRun"
