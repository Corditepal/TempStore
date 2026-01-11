#!/bin/bash

# MySQL 密码修复脚本
# 如果 MySQL root 密码不是 123456，使用此脚本修改

echo "=========================================="
echo "MySQL 密码修复脚本"
echo "=========================================="
echo ""
echo "此脚本将帮助您将 MySQL root 密码设置为 123456"
echo ""

# 提示用户输入当前 MySQL root 密码
read -sp "请输入当前 MySQL root 密码（如果不知道，请按 Ctrl+C 退出，然后重置密码）: " CURRENT_PASSWORD
echo ""

# 尝试使用当前密码连接
mysql -u root -p"$CURRENT_PASSWORD" -e "SELECT 1" > /dev/null 2>&1

if [ $? -ne 0 ]; then
    echo "❌ 密码错误或 MySQL 未运行"
    echo ""
    echo "如果 MySQL 未运行，请先启动："
    echo "  brew services start mysql"
    echo ""
    echo "如果忘记密码，需要重置 MySQL root 密码："
    echo "  1. 停止 MySQL: brew services stop mysql"
    echo "  2. 以安全模式启动: mysqld_safe --skip-grant-tables &"
    echo "  3. 连接 MySQL: mysql -u root"
    echo "  4. 执行: ALTER USER 'root'@'localhost' IDENTIFIED BY '123456';"
    echo "  5. 刷新权限: FLUSH PRIVILEGES;"
    echo "  6. 退出并重启 MySQL"
    exit 1
fi

echo "✅ MySQL 连接成功"
echo ""
echo "正在修改密码为 123456..."

# 修改密码
mysql -u root -p"$CURRENT_PASSWORD" <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '123456';
FLUSH PRIVILEGES;
EOF

if [ $? -eq 0 ]; then
    echo "✅ 密码已成功修改为 123456"
    echo ""
    echo "正在创建数据库 ebook_platform..."
    
    # 创建数据库
    mysql -u root -p123456 <<EOF
CREATE DATABASE IF NOT EXISTS ebook_platform CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
EOF
    
    if [ $? -eq 0 ]; then
        echo "✅ 数据库 ebook_platform 创建成功"
        echo ""
        echo "现在可以启动后端应用了："
        echo "  ./gradlew bootRun"
    else
        echo "⚠️  数据库创建失败，但密码已修改成功"
    fi
else
    echo "❌ 密码修改失败"
    exit 1
fi

