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
