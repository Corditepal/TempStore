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
        # 检查管理界面（如果启用）
        if curl -u $RABBITMQ_USER:$RABBITMQ_PASSWORD http://localhost:15672/api/overview >/dev/null 2>&1; then
            print_success "RabbitMQ 管理界面可访问"
        fi
        
        # 检查用户是否存在
        if rabbitmqctl list_users 2>/dev/null | grep -q $RABBITMQ_USER; then
            print_success "RabbitMQ 用户 '$RABBITMQ_USER' 存在"
        else
            print_warning "创建 RabbitMQ 用户..."
            rabbitmqctl add_user $RABBITMQ_USER $RABBITMQ_PASSWORD 2>/dev/null || true
            rabbitmqctl set_user_tags $RABBITMQ_USER administrator 2>/dev/null || true
            rabbitmqctl set_permissions -p / $RABBITMQ_USER ".*" ".*" ".*" 2>/dev/null || true
            print_success "RabbitMQ 用户配置完成"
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

# 函数：检查 Java
check_java() {
    print_info "检查 Java..."
    
    if ! command_exists java; then
        print_error "Java 未安装"
        print_warning "安装方法: brew install openjdk@25"
        print_warning "或访问: https://www.oracle.com/java/technologies/downloads/"
        return 1
    fi
    
    JAVA_VERSION=$(java -version 2>&1 | head -1 | cut -d'"' -f2 | cut -d'.' -f1)
    print_success "Java 已安装: $(java -version 2>&1 | head -1)"
    
    # 检查 Java 版本是否符合要求（需要 Java 25，但可能使用较低版本也能运行）
    if [ "$JAVA_VERSION" -ge 17 ] 2>/dev/null; then
        print_success "Java 版本符合要求 (>= 17)"
        return 0
    else
        print_warning "建议使用 Java 17 或更高版本"
        return 0
    fi
}

# 函数：生成安装脚本
generate_install_script() {
    local script_file="install-services.sh"
    
    cat > $script_file << 'EOF'
#!/bin/bash
# 自动生成的服务安装脚本

echo "开始安装所需服务..."

# 检查是否安装了 Homebrew
if ! command -v brew >/dev/null 2>&1; then
    echo "请先安装 Homebrew: https://brew.sh"
    exit 1
fi

# 安装 MySQL
echo "安装 MySQL..."
brew install mysql
brew services start mysql

# 安装 Redis
echo "安装 Redis..."
brew install redis
brew services start redis

# 安装 RabbitMQ
echo "安装 RabbitMQ..."
brew install rabbitmq
brew services start rabbitmq

# 安装 MongoDB
echo "安装 MongoDB..."
brew tap mongodb/brew
brew install mongodb-community
brew services start mongodb-community

# 安装 MinIO
echo "安装 MinIO..."
brew install minio/stable/minio

# 安装 Elasticsearch
echo "安装 Elasticsearch..."
brew install elasticsearch
brew services start elasticsearch

echo "所有服务安装完成！"
EOF
    
    chmod +x $script_file
    print_success "已生成安装脚本: $script_file"
    print_info "运行 ./$script_file 可以自动安装所有服务"
}

# 主函数
main() {
    print_section "后端项目环境配置检查"
    
    local all_ok=true
    local failed_services=()
    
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

