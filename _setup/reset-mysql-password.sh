#!/bin/bash

# ============================================
# MySQL Root 密码重置脚本
# 将 root 密码重置为: 123456
# ============================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

print_section "MySQL Root 密码重置脚本"

# 检测 MySQL 安装路径
MYSQL_BIN=""
MYSQL_SERVER=""

if [ -f "/usr/local/mysql/bin/mysql" ]; then
    MYSQL_BIN="/usr/local/mysql/bin/mysql"
    MYSQL_SERVER="/usr/local/mysql/support-files/mysql.server"
    print_info "检测到 MySQL 安装在: /usr/local/mysql"
elif [ -f "/opt/homebrew/bin/mysql" ]; then
    MYSQL_BIN="/opt/homebrew/bin/mysql"
    MYSQL_SERVER="brew services"
    print_info "检测到 MySQL 通过 Homebrew 安装"
elif command -v mysql >/dev/null 2>&1; then
    MYSQL_BIN=$(which mysql)
    print_info "检测到 MySQL: $MYSQL_BIN"
else
    print_error "未找到 MySQL，请先安装 MySQL"
    exit 1
fi

print_warning "此脚本将重置 MySQL root 密码为: 123456"
read -p "确认要继续吗? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_info "操作已取消"
    exit 0
fi

print_section "步骤 1: 停止 MySQL 服务"

if [ -f "$MYSQL_SERVER" ]; then
    print_info "停止 MySQL 服务..."
    sudo "$MYSQL_SERVER" stop || {
        print_warning "无法通过 mysql.server 停止，尝试其他方式..."
        sudo killall mysqld 2>/dev/null || true
    }
elif [ "$MYSQL_SERVER" = "brew services" ]; then
    print_info "停止 MySQL 服务..."
    brew services stop mysql || {
        print_warning "无法通过 brew services 停止，尝试其他方式..."
        sudo killall mysqld 2>/dev/null || true
    }
else
    print_info "停止 MySQL 进程..."
    sudo killall mysqld 2>/dev/null || print_warning "MySQL 可能已停止"
fi

sleep 2

print_section "步骤 2: 以安全模式启动 MySQL"

MYSQLD_SAFE=""
if [ -f "/usr/local/mysql/bin/mysqld_safe" ]; then
    MYSQLD_SAFE="/usr/local/mysql/bin/mysqld_safe"
elif [ -f "/opt/homebrew/bin/mysqld_safe" ]; then
    MYSQLD_SAFE="/opt/homebrew/bin/mysqld_safe"
elif command -v mysqld_safe >/dev/null 2>&1; then
    MYSQLD_SAFE=$(which mysqld_safe)
fi

if [ -z "$MYSQLD_SAFE" ]; then
    print_error "未找到 mysqld_safe，无法继续"
    exit 1
fi

print_info "以安全模式启动 MySQL（跳过权限检查）..."
print_warning "这需要 sudo 权限，请输入你的系统密码"

# 在后台启动安全模式的 MySQL
sudo "$MYSQLD_SAFE" --skip-grant-tables --skip-networking > /tmp/mysql_safe.log 2>&1 &

SAFE_PID=$!
print_info "等待 MySQL 安全模式启动..."
sleep 5

# 检查进程是否还在运行
if ! ps -p $SAFE_PID > /dev/null 2>&1; then
    print_error "MySQL 安全模式启动失败，请检查 /tmp/mysql_safe.log"
    exit 1
fi

print_success "MySQL 安全模式已启动"

print_section "步骤 3: 重置密码"

print_info "连接 MySQL 并重置密码..."

# 尝试连接并重置密码
if [ -f "/usr/local/mysql/bin/mysql" ]; then
    MYSQL_CLIENT="/usr/local/mysql/bin/mysql"
elif [ -f "/opt/homebrew/bin/mysql" ]; then
    MYSQL_CLIENT="/opt/homebrew/bin/mysql"
else
    MYSQL_CLIENT="mysql"
fi

# 创建临时 SQL 文件
TEMP_SQL=$(mktemp)
cat > "$TEMP_SQL" << 'SQL'
FLUSH PRIVILEGES;
ALTER USER 'root'@'localhost' IDENTIFIED BY '123456';
FLUSH PRIVILEGES;
SQL

if "$MYSQL_CLIENT" -u root < "$TEMP_SQL" 2>/dev/null; then
    print_success "密码重置成功"
else
    print_error "密码重置失败，尝试备用方法..."
    
    # 备用方法：直接更新 mysql.user 表（MySQL 8.0+）
    cat > "$TEMP_SQL" << 'SQL'
USE mysql;
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '123456';
FLUSH PRIVILEGES;
SQL
    
    if "$MYSQL_CLIENT" -u root < "$TEMP_SQL" 2>/dev/null; then
        print_success "密码重置成功（使用备用方法）"
    else
        print_error "密码重置失败"
        rm -f "$TEMP_SQL"
        sudo killall mysqld 2>/dev/null || true
        exit 1
    fi
fi

rm -f "$TEMP_SQL"

print_section "步骤 4: 停止安全模式并正常启动 MySQL"

print_info "停止安全模式的 MySQL..."
sudo killall mysqld 2>/dev/null || true
sleep 2

print_info "正常启动 MySQL..."
if [ -f "$MYSQL_SERVER" ]; then
    sudo "$MYSQL_SERVER" start
elif [ "$MYSQL_SERVER" = "brew services" ]; then
    brew services start mysql
else
    print_warning "请手动启动 MySQL 服务"
fi

sleep 3

print_section "步骤 5: 验证新密码"

print_info "测试新密码..."
if "$MYSQL_CLIENT" -uroot -p123456 -e "SELECT 1" >/dev/null 2>&1; then
    print_success "密码重置成功！现在可以使用密码 '123456' 连接 MySQL"
    
    # 创建数据库（如果不存在）
    print_info "创建项目数据库..."
    "$MYSQL_CLIENT" -uroot -p123456 -e "CREATE DATABASE IF NOT EXISTS ebook_platform CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" 2>/dev/null
    print_success "数据库 'ebook_platform' 已准备就绪"
else
    print_error "密码验证失败，请检查 MySQL 是否正常启动"
    exit 1
fi

print_section "完成"
print_success "MySQL root 密码已重置为: 123456"
print_info "现在可以运行项目了: ./gradlew bootRun"

