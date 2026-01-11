#!/usr/bin/env python3
"""
上传示例笔记文件到 MinIO 并更新数据库
"""
import os
import sys
import pymysql
from minio import Minio
from minio.error import S3Error
import uuid

# MinIO 配置
MINIO_ENDPOINT = "localhost:9000"
MINIO_ACCESS_KEY = "minioadmin"
MINIO_SECRET_KEY = "minioadmin"
MINIO_BUCKET = "notesharing"
MINIO_SECURE = False

# MySQL 配置
MYSQL_HOST = "localhost"
MYSQL_USER = "root"
MYSQL_PASSWORD = "123456"
MYSQL_DATABASE = "ebook_platform"

def upload_file_to_minio(file_path, object_name):
    """上传文件到 MinIO"""
    try:
        client = Minio(
            MINIO_ENDPOINT,
            access_key=MINIO_ACCESS_KEY,
            secret_key=MINIO_SECRET_KEY,
            secure=MINIO_SECURE
        )
        
        # 检查 bucket 是否存在，不存在则创建
        found = client.bucket_exists(MINIO_BUCKET)
        if not found:
            client.make_bucket(MINIO_BUCKET)
            print(f"✅ 创建 bucket: {MINIO_BUCKET}")
        
        # 上传文件
        client.fput_object(
            MINIO_BUCKET,
            object_name,
            file_path,
            content_type="text/markdown"
        )
        
        print(f"✅ 上传成功: {object_name}")
        return object_name
        
    except S3Error as e:
        print(f"❌ MinIO 错误: {e}")
        return None
    except Exception as e:
        print(f"❌ 上传失败: {e}")
        return None

def update_database(note_id, filename):
    """更新数据库中的 filename 字段"""
    try:
        connection = pymysql.connect(
            host=MYSQL_HOST,
            user=MYSQL_USER,
            password=MYSQL_PASSWORD,
            database=MYSQL_DATABASE,
            charset='utf8mb4'
        )
        
        with connection.cursor() as cursor:
            sql = "UPDATE notes SET filename = %s WHERE id = %s"
            cursor.execute(sql, (filename, note_id))
            connection.commit()
            print(f"✅ 数据库更新成功: note_id={note_id}, filename={filename}")
        
        connection.close()
        return True
        
    except Exception as e:
        print(f"❌ 数据库更新失败: {e}")
        return False

def main():
    # 文件映射：笔记ID -> 文件路径
    file_mapping = {
        1: "_setup/示例笔记内容/vue3-composition-api-guide.md",
        2: "_setup/示例笔记内容/element-plus-tips.md"
    }
    
    # 笔记标题映射（用于生成对象名）
    title_mapping = {
        1: "vue3-composition-api-guide",
        2: "element-plus-tips"
    }
    
    print("🚀 开始上传文件到 MinIO...\n")
    
    for note_id, file_path in file_mapping.items():
        if not os.path.exists(file_path):
            print(f"❌ 文件不存在: {file_path}")
            continue
        
        # 生成对象名（使用 UUID + 原始文件名，模拟后端逻辑）
        original_filename = os.path.basename(file_path)
        object_name = f"{uuid.uuid4()}_{original_filename}"
        
        print(f"\n📄 处理笔记 ID {note_id}: {title_mapping[note_id]}")
        print(f"   文件路径: {file_path}")
        print(f"   对象名: {object_name}")
        
        # 上传到 MinIO
        uploaded_name = upload_file_to_minio(file_path, object_name)
        
        if uploaded_name:
            # 更新数据库
            update_database(note_id, uploaded_name)
        else:
            print(f"❌ 跳过数据库更新（上传失败）")
    
    print("\n✅ 所有文件处理完成！")

if __name__ == "__main__":
    main()

