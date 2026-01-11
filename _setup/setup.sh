#!/bin/bash

# ============================================
# 后端项目一键配置脚本
# 适用于 macOS/Linux
# ============================================

set -e  # 遇到错误立即退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置信息
MYSQL_HOST="localhost"
MYSQL_PORT="3306"
MYSQL_USER="root"
MYSQL_PASSWORD="123456"
MYSQL_DATABASE="ebook_platform"

REDIS_HOST="localhost"
REDIS_PORT="6379"

RABBITMQ_HOST="localhost"
RABBITMQ_PORT="5672"
RABBITMQ_USER="admin"
RABBITMQ_PASSWORD="admin"

MONGODB_HOST="localhost"
MONGODB_PORT="27017"
MONGODB_DATABASE="note_db"

MINIO_ENDPOINT="http://localhost:9000"
MINIO_ACCESS_KEY="minioadmin"
MINIO_SECRET_KEY="minioadmin"
MINIO_BUCKET="notesharing"

ELASTICSEARCH_HOST="localhost"
ELASTICSEARCH_PORT="9200"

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
    local service=$2
    
    if lsof -Pi :$port -sTCP:LISTEN -t >/dev/null 2>&1; then
        print_success "$service 正在运行 (端口 $port)"
        return 0
    else
        print_error "$service 未运行 (端口 $port)"
        return 1
    fi
}

# 函数：检查 MySQL
check_mysql() {
    print_info "检查 MySQL..."
    
    if ! command_exists mysql; then
        print_error "MySQL 未安装"
        print_warning "安装方法: brew install mysql"
        print_warning "或访问: https://dev.mysql.com/downloads/mysql/"
        return 1
    fi
    
    if check_port $MYSQL_PORT "MySQL"; then
        # 尝试连接数据库
        if mysql -h$MYSQL_HOST -P$MYSQL_PORT -u$MYSQL_USER -p$MYSQL_PASSWORD -e "SELECT 1" >/dev/null 2>&1; then
            print_success "MySQL 连接成功"
            
            # 检查数据库是否存在
            if mysql -h$MYSQL_HOST -P$MYSQL_PORT -u$MYSQL_USER -p$MYSQL_PASSWORD -e "USE $MYSQL_DATABASE" >/dev/null 2>&1; then
                print_success "数据库 '$MYSQL_DATABASE' 已存在"
            else
                print_warning "数据库 '$MYSQL_DATABASE' 不存在，正在创建..."
                mysql -h$MYSQL_HOST -P$MYSQL_PORT -u$MYSQL_USER -p$MYSQL_PASSWORD -e "CREATE DATABASE IF NOT EXISTS $MYSQL_DATABASE CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" 2>/dev/null
                if [ $? -eq 0 ]; then
                    print_success "数据库 '$MYSQL_DATABASE' 创建成功"
                else
                    print_error "数据库创建失败，请手动创建"
                    return 1
                fi
            fi
            return 0
        else
            print_error "MySQL 连接失败，请检查用户名和密码"
            print_warning "当前配置: 用户名=$MYSQL_USER, 密码=$MYSQL_PASSWORD"
            return 1
        fi
    else
        print_warning "启动方法: brew services start mysql"
        print_warning "或: sudo systemctl start mysql"
        return 1
    fi
}

# 函数：检查 Redis
check_redis() {
    print_info "检查 Redis..."
    
    if ! command_exists redis-cli; then
        print_error "Redis 未安装"
        print_warning "安装方法: brew install redis"
        return 1
    fi
    
    if check_port $REDIS_PORT "Redis"; then
        if redis-cli -h $REDIS_HOST -p $REDIS_PORT ping >/dev/null 2>&1; then
            print_success "Redis 连接成功"
            return 0
        else
            print_error "Redis 连接失败"
            return 1
        fi
    else
        print_warning "启动方法: brew services start redis"
        print_warning "或: redis-server"
        return 1
    fi
}

# 函数：检查 RabbitMQ
check_rabbitmq() {
    print_info "检查 RabbitMQ..."
    
    if ! command_exists rabbitmqctl; then
        print_error "RabbitMQ 未安装"
        print_warning "安装方法: brew install rabbitmq"
        return 1
    fi
    
    if check_port $RABBITMQ_PORT "RabbitMQ"; then
        # 等待 RabbitMQ 完全启动（最多等待 10 秒）
        local wait_count=0
        while [ $wait_count -lt 10 ]; do
            if rabbitmqctl status >/dev/null 2>&1; then
                break
            fi
            sleep 1
            wait_count=$((wait_count + 1))
        done
        
        # 检查用户是否存在并创建
        if rabbitmqctl list_users 2>/dev/null | grep -q "^$RABBITMQ_USER"; then
            print_success "RabbitMQ 用户 '$RABBITMQ_USER' 存在"
        else
            print_warning "创建 RabbitMQ 用户 '$RABBITMQ_USER'..."
            if rabbitmqctl add_user $RABBITMQ_USER $RABBITMQ_PASSWORD 2>/dev/null; then
                rabbitmqctl set_user_tags $RABBITMQ_USER administrator 2>/dev/null || true
                rabbitmqctl set_permissions -p / $RABBITMQ_USER ".*" ".*" ".*" 2>/dev/null || true
                print_success "RabbitMQ 用户 '$RABBITMQ_USER' 配置完成"
            else
                print_error "创建 RabbitMQ 用户失败，请手动创建"
            fi
        fi
        
        # 检查管理界面（如果启用）
        if curl -s -u $RABBITMQ_USER:$RABBITMQ_PASSWORD http://localhost:15672/api/overview >/dev/null 2>&1; then
            print_success "RabbitMQ 管理界面可访问"
        else
            print_warning "RabbitMQ 管理界面不可访问（可能未启用管理插件）"
        fi
        
        return 0
    else
        print_warning "启动方法: brew services start rabbitmq"
        print_warning "或: rabbitmq-server"
        return 1
    fi
}

# 函数：检查 MongoDB
check_mongodb() {
    print_info "检查 MongoDB..."
    
    if ! command_exists mongosh && ! command_exists mongo; then
        print_error "MongoDB 未安装"
        print_warning "安装方法: brew install mongodb-community"
        return 1
    fi
    
    if check_port $MONGODB_PORT "MongoDB"; then
        # 尝试连接
        if mongosh --quiet --eval "db.version()" >/dev/null 2>&1 || mongo --quiet --eval "db.version()" >/dev/null 2>&1; then
            print_success "MongoDB 连接成功"
            return 0
        else
            print_error "MongoDB 连接失败"
            return 1
        fi
    else
        print_warning "启动方法: brew services start mongodb-community"
        print_warning "或: mongod --config /usr/local/etc/mongod.conf"
        return 1
    fi
}

# 函数：检查 MinIO
check_minio() {
    print_info "检查 MinIO..."
    
    if ! command_exists mc; then
        print_warning "MinIO 客户端 (mc) 未安装，跳过 bucket 检查"
        print_warning "安装方法: brew install minio/stable/minio"
    fi
    
    if check_port 9000 "MinIO"; then
        # 尝试连接 MinIO
        if curl -s $MINIO_ENDPOINT/minio/health/live >/dev/null 2>&1; then
            print_success "MinIO 服务运行中"
            
            # 如果安装了 mc，检查 bucket
            if command_exists mc; then
                if mc alias ls 2>/dev/null | grep -q local; then
                    if mc ls local/$MINIO_BUCKET >/dev/null 2>&1; then
                        print_success "Bucket '$MINIO_BUCKET' 已存在"
                    else
                        print_warning "创建 bucket '$MINIO_BUCKET'..."
                        mc mb local/$MINIO_BUCKET 2>/dev/null || true
                        print_success "Bucket 创建完成"
                    fi
                else
                    print_warning "配置 MinIO 客户端:"
                    print_warning "  mc alias set local $MINIO_ENDPOINT $MINIO_ACCESS_KEY $MINIO_SECRET_KEY"
                fi
            fi
            return 0
        else
            print_error "MinIO 服务无响应"
            return 1
        fi
    else
        print_warning "启动方法: minio server ~/minio-data"
        print_warning "或使用 Docker: docker run -p 9000:9000 -p 9001:9001 minio/minio server /data --console-address \":9001\""
        return 1
    fi
}

# 函数：检查 Elasticsearch
check_elasticsearch() {
    print_info "检查 Elasticsearch..."
    
    if check_port $ELASTICSEARCH_PORT "Elasticsearch"; then
        if curl -s http://$ELASTICSEARCH_HOST:$ELASTICSEARCH_PORT >/dev/null 2>&1; then
            print_success "Elasticsearch 连接成功"
            # 显示版本信息
            VERSION=$(curl -s http://$ELASTICSEARCH_HOST:$ELASTICSEARCH_PORT | grep -o '"number":"[^"]*"' | head -1 | cut -d'"' -f4)
            if [ ! -z "$VERSION" ]; then
                print_info "Elasticsearch 版本: $VERSION"
            fi
            return 0
        else
            print_error "Elasticsearch 无响应"
            return 1
        fi
    else
        print_warning "启动方法: brew services start elasticsearch"
        print_warning "或使用 Docker: docker run -p 9200:9200 -p 9300:9300 -e \"discovery.type=single-node\" docker.elastic.co/elasticsearch/elasticsearch:8.18.1"
        return 1
    fi
}

# 函数：修复文件行结束符（CRLF -> LF）
fix_line_endings() {
    print_info "检查并修复文件行结束符..."
    
    # 获取项目根目录
    local project_root="$(cd "$(dirname "$0")/.." && pwd)"
    local files_fixed=0
    
    # 需要检查和修复的文件列表
    local files_to_check=(
        "$project_root/gradlew"
        "$project_root/gradlew.bat"
        "$project_root/_setup/setup.sh"
        "$project_root/_setup/install-services.sh"
        "$project_root/_setup/shutdown.sh"
        "$project_root/_setup/quick-check.sh"
    )
    
    for file in "${files_to_check[@]}"; do
        if [ -f "$file" ]; then
            # 检查文件是否有 CRLF 行结束符
            if file "$file" 2>/dev/null | grep -q "CRLF\|with CRLF"; then
                print_warning "发现 CRLF 行结束符: $(basename "$file")"
                # 使用 sed 移除回车符（macOS 和 Linux 兼容）
                if sed -i.bak 's/\r$//' "$file" 2>/dev/null || sed -i '' 's/\r$//' "$file" 2>/dev/null; then
                    # 删除备份文件（如果存在）
                    rm -f "${file}.bak" 2>/dev/null
                    print_success "已修复: $(basename "$file")"
                    files_fixed=$((files_fixed + 1))
                else
                    print_warning "无法修复: $(basename "$file")"
                fi
            fi
            
            # 确保 gradlew 有执行权限
            if [[ "$file" == *"gradlew" ]] && [ ! -x "$file" ]; then
                chmod +x "$file" 2>/dev/null && print_success "已添加执行权限: $(basename "$file")"
            fi
        fi
    done
    
    if [ $files_fixed -gt 0 ]; then
        print_success "已修复 $files_fixed 个文件的行结束符"
    else
        print_success "所有文件行结束符正常"
    fi
    
    return 0
}

# 函数：检查 Java
check_java() {
    print_info "检查 Java..."
    
    if ! command_exists java; then
        print_error "Java 未安装"
        print_warning "项目要求: Java 25 (LTS)"
        print_warning "安装方法:"
        print_warning "  1. Homebrew: brew install openjdk@25"
        print_warning "  2. 或访问: https://www.oracle.com/java/technologies/downloads/"
        print_warning "  3. 或使用 jenv 管理多个版本"
        return 1
    fi
    
    # 尝试获取 Java 版本
    JAVA_VERSION_OUTPUT=$(java -version 2>&1 | head -1)
    print_success "Java 已安装: $JAVA_VERSION_OUTPUT"
    
    # 提取主版本号（处理不同的版本格式）
    JAVA_VERSION=$(echo "$JAVA_VERSION_OUTPUT" | grep -oE 'version "?([0-9]+)' | grep -oE '[0-9]+' | head -1)
    
    if [ -z "$JAVA_VERSION" ]; then
        # 如果无法解析版本，尝试其他方法
        JAVA_VERSION=$(java -version 2>&1 | awk -F '"' '/version/ {print $2}' | cut -d'.' -f1)
    fi
    
    # 检查 Java 版本是否符合要求（项目要求 Java 25）
    if [ ! -z "$JAVA_VERSION" ] && [ "$JAVA_VERSION" -ge 25 ] 2>/dev/null; then
        print_success "Java 版本符合要求 (>= 25)"
        return 0
    elif [ ! -z "$JAVA_VERSION" ] && [ "$JAVA_VERSION" -ge 17 ] 2>/dev/null; then
        print_warning "当前版本: Java $JAVA_VERSION"
        print_warning "项目推荐: Java 25 (LTS)"
        print_warning "可以使用当前版本，但建议升级到 Java 25 以获得最佳兼容性"
        return 0
    else
        print_warning "无法确定 Java 版本，建议使用 Java 25"
        return 0
    fi
}

# 函数：生成安装脚本
generate_install_script() {
    # 获取 _setup 文件夹路径（脚本所在目录）
    local setup_dir="$(cd "$(dirname "$0")" && pwd)"
    local script_file="$setup_dir/install-services.sh"
    
    cat > $script_file << 'EOF'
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
EOF
    
    chmod +x $script_file
    print_success "已生成安装脚本: $script_file"
    print_info "运行 ./_setup/install-services.sh 可以自动安装所有服务"
}

# 主函数
main() {
    print_section "后端项目环境配置检查"
    
    local all_ok=true
    local failed_services=()
    
    # 首先修复文件行结束符问题（避免后续执行错误）
    fix_line_endings
    
    # 检查 Java
    if ! check_java; then
        all_ok=false
        failed_services+=("Java")
    fi
    
    echo ""
    print_section "检查必需服务"
    
    # 检查 MySQL
    if ! check_mysql; then
        all_ok=false
        failed_services+=("MySQL")
    fi
    
    # 检查 Redis
    if ! check_redis; then
        all_ok=false
        failed_services+=("Redis")
    fi
    
    # 检查 RabbitMQ
    if ! check_rabbitmq; then
        all_ok=false
        failed_services+=("RabbitMQ")
    fi
    
    # 检查 MongoDB
    if ! check_mongodb; then
        all_ok=false
        failed_services+=("MongoDB")
    fi
    
    # 检查 MinIO
    if ! check_minio; then
        all_ok=false
        failed_services+=("MinIO")
    fi
    
    # 检查 Elasticsearch
    if ! check_elasticsearch; then
        all_ok=false
        failed_services+=("Elasticsearch")
    fi
    
    echo ""
    print_section "检查结果汇总"
    
    if [ "$all_ok" = true ]; then
        print_success "所有服务检查通过！环境配置完成 ✓"
        echo ""
        print_info "现在可以启动项目了:"
        echo "  cd $(cd "$(dirname "$0")/.." && pwd)"
        echo "  ./gradlew bootRun"
        echo ""
        print_info "或访问 Swagger UI:"
        echo "  http://localhost:8080/swagger-ui.html"
    else
        print_error "以下服务需要配置:"
        for service in "${failed_services[@]}"; do
            echo "  - $service"
        done
        echo ""
        print_warning "请根据上面的提示安装和启动缺失的服务"
        echo ""
        read -p "是否生成自动安装脚本? (y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            generate_install_script
        fi
    fi
    
    echo ""
    print_info "配置完成！"
}

# 运行主函数
main

