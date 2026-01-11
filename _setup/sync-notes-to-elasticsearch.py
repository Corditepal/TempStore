#!/usr/bin/env python3
"""
将数据库中的笔记同步到 Elasticsearch
"""
import pymysql
import requests
import json
from datetime import datetime

# MySQL 配置
MYSQL_HOST = "localhost"
MYSQL_USER = "root"
MYSQL_PASSWORD = "123456"
MYSQL_DATABASE = "ebook_platform"

# Elasticsearch 配置
ES_HOST = "http://localhost:9200"
ES_INDEX = "notes"

def get_notes_from_db():
    """从数据库获取所有笔记及其关联信息"""
    try:
        connection = pymysql.connect(
            host=MYSQL_HOST,
            user=MYSQL_USER,
            password=MYSQL_PASSWORD,
            database=MYSQL_DATABASE,
            charset='utf8mb4',
            use_unicode=True,
            init_command="SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci"
        )
        
        sql = """
        SELECT 
            n.id,
            n.title,
            n.filename,
            n.created_at,
            n.updated_at,
            nb.name AS notebook_name,
            ns.name AS space_name,
            u.username AS author_name,
            t.name AS tag_name
        FROM notes n
        JOIN notebooks nb ON n.notebook_id = nb.id
        JOIN note_spaces ns ON nb.space_id = ns.id
        JOIN users u ON ns.user_id = u.id
        JOIN tags t ON ns.tag_id = t.id
        ORDER BY n.id
        """
        
        with connection.cursor(pymysql.cursors.DictCursor) as cursor:
            cursor.execute(sql)
            notes = cursor.fetchall()
            # 确保所有字符串字段正确解码
            for note in notes:
                for key, value in note.items():
                    if isinstance(value, bytes):
                        note[key] = value.decode('utf-8')
                    elif isinstance(value, str):
                        # 如果已经是字符串，确保编码正确
                        try:
                            note[key] = value.encode('latin1').decode('utf-8')
                        except:
                            pass  # 如果已经是正确的 UTF-8，保持原样
        
        connection.close()
        return notes
        
    except Exception as e:
        print(f"❌ 数据库查询失败: {e}")
        return []

def get_file_content_from_minio(filename):
    """从 MinIO 获取文件内容（简化版，实际应该通过后端 API）"""
    # 这里我们直接读取本地文件作为示例
    # 实际应该通过后端 API 或 MinIO SDK 获取
    try:
        if "vue3-composition-api-guide" in filename:
            with open("_setup/示例笔记内容/vue3-composition-api-guide.md", "r", encoding="utf-8") as f:
                content = f.read()
        elif "element-plus-tips" in filename:
            with open("_setup/示例笔记内容/element-plus-tips.md", "r", encoding="utf-8") as f:
                content = f.read()
        else:
            content = ""
        
        # 提取内容摘要（前500字符）
        return content[:500] if content else ""
    except Exception as e:
        print(f"⚠️  无法读取文件内容: {e}")
        return ""

def create_es_document(note):
    """创建 Elasticsearch 文档"""
    # 获取文件内容摘要
    content_summary = get_file_content_from_minio(note['filename'])
    
    # 如果没有内容，使用标题作为摘要
    if not content_summary:
        content_summary = note['title']
    
    # 构建标签列表
    tags = [note['tag_name']] if note['tag_name'] else []
    
    # 格式化时间（Elasticsearch 需要 ISO 8601 格式）
    updated_at = note['updated_at']
    if isinstance(updated_at, datetime):
        # 转换为 ISO 8601 格式：2025-12-26T08:50:23
        updated_at_str = updated_at.strftime("%Y-%m-%dT%H:%M:%S")
    else:
        # 如果是字符串，尝试转换
        try:
            dt = datetime.strptime(str(updated_at), "%Y-%m-%d %H:%M:%S")
            updated_at_str = dt.strftime("%Y-%m-%dT%H:%M:%S")
        except:
            updated_at_str = "2025-12-26T08:50:23"  # 默认值
    
    doc = {
        "id": note['id'],
        "title": note['title'],
        "contentSummary": content_summary,
        "tags": tags,
        "authorName": note['author_name'],
        "viewCount": 0,
        "likeCount": 0,
        "favoriteCount": 0,
        "commentCount": 0,
        "updatedAt": updated_at_str
    }
    
    return doc

def index_to_elasticsearch(doc):
    """将文档索引到 Elasticsearch"""
    try:
        url = f"{ES_HOST}/{ES_INDEX}/_doc/{doc['id']}"
        # 确保 JSON 编码使用 UTF-8
        json_str = json.dumps(doc, ensure_ascii=False)
        response = requests.put(
            url,
            data=json_str.encode('utf-8'),
            headers={"Content-Type": "application/json; charset=utf-8"}
        )
        
        if response.status_code in [200, 201]:
            print(f"✅ 索引成功: {doc['id']} - {doc['title']}")
            return True
        else:
            print(f"❌ 索引失败: {doc['id']} - {response.status_code} - {response.text}")
            return False
            
    except Exception as e:
        print(f"❌ 索引错误: {doc['id']} - {e}")
        return False

def main():
    print("🚀 开始同步笔记到 Elasticsearch...\n")
    
    # 1. 从数据库获取笔记
    notes = get_notes_from_db()
    
    if not notes:
        print("❌ 数据库中没有笔记")
        return
    
    print(f"📋 找到 {len(notes)} 条笔记\n")
    
    # 2. 检查 Elasticsearch 索引是否存在
    try:
        response = requests.head(f"{ES_HOST}/{ES_INDEX}")
        if response.status_code == 404:
            print(f"⚠️  索引 {ES_INDEX} 不存在，将自动创建\n")
    except Exception as e:
        print(f"❌ 无法连接到 Elasticsearch: {e}")
        return
    
    # 3. 同步每条笔记
    success_count = 0
    for note in notes:
        print(f"📄 处理笔记 ID {note['id']}: {note['title']}")
        
        # 创建 ES 文档
        doc = create_es_document(note)
        
        # 索引到 ES
        if index_to_elasticsearch(doc):
            success_count += 1
        
        print()
    
    print(f"✅ 同步完成！成功: {success_count}/{len(notes)}")
    
    # 4. 验证索引
    try:
        response = requests.get(f"{ES_HOST}/{ES_INDEX}/_count")
        if response.status_code == 200:
            count = response.json().get('count', 0)
            print(f"📊 Elasticsearch 中的笔记数量: {count}")
    except Exception as e:
        print(f"⚠️  无法验证索引: {e}")

if __name__ == "__main__":
    main()

