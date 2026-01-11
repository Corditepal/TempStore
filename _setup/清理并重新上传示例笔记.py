#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
清理现有示例笔记并重新通过后端 API 上传

功能：
1. 清除现有的两份示例笔记（ID 1 和 2）
   - MySQL 数据库
   - Redis 缓存
   - MinIO 对象存储
   - Elasticsearch 索引
2. 通过后端 API 正常上传示例笔记
"""
import requests
import pymysql
from minio import Minio
from minio.error import S3Error
import json
import os
import sys
import time

# 可选依赖
try:
    from elasticsearch import Elasticsearch
    ES_AVAILABLE = True
except ImportError:
    ES_AVAILABLE = False
    print("⚠️  elasticsearch 库未安装，将跳过 Elasticsearch 直接操作（可通过 API 清理）")

try:
    import redis
    REDIS_AVAILABLE = True
except ImportError:
    REDIS_AVAILABLE = False
    print("⚠️  redis 库未安装，将跳过 Redis 直接操作（可通过后端 API 清理）")

# 配置
BACKEND_URL = "http://localhost:8080"
ADMIN_EMAIL = "admin@example.com"
ADMIN_PASSWORD = "admin123"

# MySQL 配置
MYSQL_HOST = "localhost"
MYSQL_PORT = 3306
MYSQL_USER = "root"
MYSQL_PASSWORD = "123456"
MYSQL_DATABASE = "ebook_platform"

# MinIO 配置
MINIO_ENDPOINT = "localhost:9000"
MINIO_ACCESS_KEY = "minioadmin"
MINIO_SECRET_KEY = "minioadmin"
MINIO_BUCKET = "notesharing"

# Elasticsearch 配置
ES_HOST = "localhost"
ES_PORT = 9200
ES_INDEX = "notes"

# Redis 配置（通过后端 API 或直接连接）
REDIS_HOST = "localhost"
REDIS_PORT = 6379

# 示例笔记配置
NOTEBOOK_ID = 1  # 假设使用 ID 为 1 的笔记本
SAMPLE_NOTES = [
    {
        "title": "Vue 3 组合式 API 入门指南",
        "fileType": "MD",
        "filePath": "_setup/示例笔记内容/vue3-composition-api-guide.md"
    },
    {
        "title": "Element Plus 组件使用技巧",
        "fileType": "MD",
        "filePath": "_setup/示例笔记内容/element-plus-tips.md"
    }
]

def get_auth_token():
    """获取管理员认证 token"""
    try:
        response = requests.post(
            f"{BACKEND_URL}/api/v1/auth/login",
            json={
                "email": ADMIN_EMAIL,
                "password": ADMIN_PASSWORD
            },
            headers={"Content-Type": "application/json"},
            timeout=10
        )
        response.raise_for_status()
        data = response.json()
        
        # 登录 API 直接返回 {"token": "..."} 格式
        if "token" in data:
            token = data["token"]
            if token:
                print(f"✅ Token 获取成功")
                return token
            else:
                print(f"❌ Token 为空，响应: {data}")
                return None
        # 或者可能是标准响应格式
        elif data.get("code") == 200:
            token = data.get("data", {}).get("token")
            if token:
                print(f"✅ Token 获取成功")
                return token
            else:
                print(f"❌ Token 为空，响应: {data}")
                return None
        else:
            error_msg = data.get("message") or data.get("error") or "未知错误"
            print(f"❌ 登录失败: {error_msg}")
            print(f"   完整响应: {data}")
            return None
    except requests.exceptions.RequestException as e:
        print(f"❌ 网络请求失败: {e}")
        return None
    except Exception as e:
        print(f"❌ 获取 token 失败: {e}")
        import traceback
        traceback.print_exc()
        return None

def delete_note_from_mysql(note_id):
    """从 MySQL 删除笔记"""
    try:
        conn = pymysql.connect(
            host=MYSQL_HOST,
            port=MYSQL_PORT,
            user=MYSQL_USER,
            password=MYSQL_PASSWORD,
            database=MYSQL_DATABASE,
            charset='utf8mb4'
        )
        with conn.cursor() as cursor:
            # 先获取 filename，用于删除 MinIO 文件
            cursor.execute("SELECT filename FROM notes WHERE id = %s", (note_id,))
            result = cursor.fetchone()
            filename = result[0] if result else None
            
            # 删除笔记
            cursor.execute("DELETE FROM notes WHERE id = %s", (note_id,))
            conn.commit()
            print(f"✅ MySQL 删除成功: note_id={note_id}")
            return filename
    except Exception as e:
        print(f"❌ MySQL 删除失败 (note_id={note_id}): {e}")
        return None
    finally:
        if conn:
            conn.close()

def delete_file_from_minio(filename):
    """从 MinIO 删除文件"""
    if not filename:
        return
    try:
        client = Minio(
            MINIO_ENDPOINT,
            access_key=MINIO_ACCESS_KEY,
            secret_key=MINIO_SECRET_KEY,
            secure=False
        )
        client.remove_object(MINIO_BUCKET, filename)
        print(f"✅ MinIO 删除成功: {filename}")
    except S3Error as e:
        print(f"❌ MinIO 删除失败 ({filename}): {e}")
    except Exception as e:
        print(f"❌ MinIO 删除失败 ({filename}): {e}")

def delete_from_elasticsearch(note_id):
    """从 Elasticsearch 删除文档"""
    if not ES_AVAILABLE:
        print(f"⚠️  跳过 Elasticsearch 直接删除（库未安装）")
        return
    try:
        es = Elasticsearch([{'host': ES_HOST, 'port': ES_PORT, 'scheme': 'http'}])
        es.delete(index=ES_INDEX, id=note_id, ignore=[404])
        print(f"✅ Elasticsearch 删除成功: note_id={note_id}")
    except Exception as e:
        print(f"❌ Elasticsearch 删除失败 (note_id={note_id}): {e}")

def clear_redis_cache():
    """清除 Redis 缓存（搜索缓存）"""
    if not REDIS_AVAILABLE:
        print("⚠️  跳过 Redis 直接清理（库未安装）")
        return
    try:
        r = redis.Redis(host=REDIS_HOST, port=REDIS_PORT, decode_responses=True)
        
        # 清除所有搜索相关的缓存
        keys = r.keys("admin:search:*")
        if keys:
            r.delete(*keys)
            print(f"✅ Redis 缓存清除成功: 删除了 {len(keys)} 个键")
        else:
            print("ℹ️  Redis 中没有搜索缓存")
    except Exception as e:
        print(f"⚠️  Redis 清理失败: {e}")

def delete_note_via_api(note_id, token):
    """通过后端 API 删除笔记（会同时清理 MinIO 和 ES）"""
    try:
        response = requests.delete(
            f"{BACKEND_URL}/api/v1/noting/notes",
            json={"noteId": note_id},
            headers={
                "Content-Type": "application/json",
                "Authorization": f"Bearer {token}"
            },
            timeout=10
        )
        
        # DELETE 请求可能返回 200 或 204
        if response.status_code in [200, 204]:
            # 尝试解析 JSON 响应
            try:
                data = response.json()
                if data.get("code") == 200:
                    print(f"✅ API 删除成功: note_id={note_id}")
                    return True
                else:
                    error_msg = data.get("message") or data.get("error") or f"HTTP {response.status_code}"
                    print(f"❌ API 删除失败: {error_msg}")
                    return False
            except:
                # 如果没有 JSON 响应，204 也算成功
                if response.status_code == 204:
                    print(f"✅ API 删除成功: note_id={note_id}")
                    return True
                else:
                    print(f"❌ API 删除失败: HTTP {response.status_code}")
                    return False
        else:
            # 其他状态码
            try:
                data = response.json()
                error_msg = data.get("message") or data.get("error") or f"HTTP {response.status_code}"
                print(f"❌ API 删除失败: {error_msg}")
            except:
                print(f"❌ API 删除失败: HTTP {response.status_code}, 响应: {response.text[:200]}")
            return False
    except requests.exceptions.RequestException as e:
        print(f"❌ API 删除失败 (note_id={note_id}): {e}")
        return False
    except Exception as e:
        print(f"❌ API 删除失败 (note_id={note_id}): {e}")
        return False

def upload_note_via_api(note_info, token):
    """通过后端 API 上传笔记"""
    try:
        # 读取文件
        if not os.path.exists(note_info["filePath"]):
            print(f"❌ 文件不存在: {note_info['filePath']}")
            return None
        
        with open(note_info["filePath"], "rb") as f:
            files = {
                "file": (os.path.basename(note_info["filePath"]), f, "text/markdown")
            }
            
            meta = {
                "title": note_info["title"],
                "fileType": note_info["fileType"],
                "notebookId": NOTEBOOK_ID
            }
            
            data = {
                "meta": json.dumps(meta, ensure_ascii=False)
            }
            
            response = requests.post(
                f"{BACKEND_URL}/api/v1/noting/notes/create",
                files=files,
                data=data,
                headers={
                    "Authorization": f"Bearer {token}"
                }
            )
            response.raise_for_status()
            result = response.json()
            
            if result.get("code") == 200:
                note_vo = result.get("data", {})
                note_id = note_vo.get("id")
                print(f"✅ 上传成功: {note_info['title']} (ID: {note_id})")
                return note_id
            else:
                print(f"❌ 上传失败: {result.get('message')}")
                return None
    except Exception as e:
        print(f"❌ 上传失败 ({note_info['title']}): {e}")
        return None

def main():
    print("=" * 60)
    print("清理并重新上传示例笔记")
    print("=" * 60)
    print()
    
    # 1. 获取认证 token
    print("🔐 步骤 1: 获取管理员认证 token...")
    token = get_auth_token()
    if not token:
        print("❌ 无法获取认证 token，退出")
        return
    print(f"✅ Token 获取成功\n")
    
    # 2. 清除现有示例笔记
    print("🗑️  步骤 2: 清除现有示例笔记...")
    note_ids_to_delete = [1, 2]
    
    for note_id in note_ids_to_delete:
        print(f"\n📄 处理笔记 ID {note_id}:")
        
        # 方法1: 尝试通过 API 删除（推荐，会自动清理 MinIO 和 ES）
        if delete_note_via_api(note_id, token):
            continue
        
        # 方法2: 如果 API 删除失败，手动清理
        print(f"   尝试手动清理...")
        filename = delete_note_from_mysql(note_id)
        if filename:
            delete_file_from_minio(filename)
        delete_from_elasticsearch(note_id)
    
    print()
    
    # 3. 清除 Redis 缓存
    print("🗑️  步骤 3: 清除 Redis 缓存...")
    clear_redis_cache()
    print()
    
    # 4. 等待一下，确保删除操作完成
    import time
    print("⏳ 等待 2 秒，确保删除操作完成...")
    time.sleep(2)
    print()
    
    # 5. 通过后端 API 上传示例笔记
    print("📤 步骤 4: 通过后端 API 上传示例笔记...")
    uploaded_notes = []
    
    for note_info in SAMPLE_NOTES:
        print(f"\n📄 上传: {note_info['title']}")
        note_id = upload_note_via_api(note_info, token)
        if note_id:
            uploaded_notes.append({
                "id": note_id,
                "title": note_info["title"]
            })
        time.sleep(1)  # 避免请求过快
    
    print()
    
    # 6. 验证结果
    print("✅ 步骤 5: 验证上传结果...")
    print(f"\n📊 上传结果:")
    for note in uploaded_notes:
        print(f"  - ID: {note['id']}, 标题: {note['title']}")
    
    # 验证 Elasticsearch
    print(f"\n🔍 验证 Elasticsearch 索引...")
    if ES_AVAILABLE:
        try:
            es = Elasticsearch([{'host': ES_HOST, 'port': ES_PORT, 'scheme': 'http'}])
            count_res = es.count(index=ES_INDEX)
            print(f"  Elasticsearch 中的笔记数量: {count_res['count']}")
            
            # 搜索验证
            for note in uploaded_notes:
                search_res = es.search(
                    index=ES_INDEX,
                    body={"query": {"term": {"id": note["id"]}}}
                )
                if search_res["hits"]["total"]["value"] > 0:
                    hit = search_res["hits"]["hits"][0]["_source"]
                    print(f"  ✅ 笔记 ID {note['id']} 已索引: {hit.get('title', 'N/A')}")
        except Exception as e:
            print(f"  ⚠️  Elasticsearch 验证失败: {e}")
    else:
        # 通过 API 验证
        try:
            response = requests.post(
                f"{BACKEND_URL}/api/v1/admin/search/notes",
                json={"keyword": "vue"},
                headers={
                    "Content-Type": "application/json",
                    "Authorization": f"Bearer {token}"
                }
            )
            if response.status_code == 200:
                data = response.json()
                if data.get("code") == 200:
                    results = data.get("data", [])
                    print(f"  Elasticsearch 搜索结果数量: {len(results)}")
                    for result in results:
                        print(f"  ✅ 笔记 ID {result.get('noteId')}: {result.get('title', 'N/A')}")
        except Exception as e:
            print(f"  ⚠️  API 验证失败: {e}")
    
    print()
    print("=" * 60)
    print("✅ 完成！")
    print("=" * 60)

if __name__ == "__main__":
    main()

