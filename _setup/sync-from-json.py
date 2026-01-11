#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
从 MySQL JSON 导出文件同步到 Elasticsearch（避免编码问题）
"""
import json
import requests
import sys

# 设置默认编码
if sys.stdout.encoding != 'utf-8':
    import io
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

ES_HOST = "http://localhost:9200"
ES_INDEX = "notes"

def get_file_content(filename):
    """获取文件内容摘要"""
    try:
        if "vue3-composition-api-guide" in filename:
            with open("_setup/示例笔记内容/vue3-composition-api-guide.md", "r", encoding="utf-8") as f:
                return f.read()[:500]
        elif "element-plus-tips" in filename:
            with open("_setup/示例笔记内容/element-plus-tips.md", "r", encoding="utf-8") as f:
                return f.read()[:500]
    except Exception as e:
        print(f"⚠️  无法读取文件: {e}")
    return ""

def index_to_elasticsearch(doc):
    """将文档索引到 Elasticsearch"""
    try:
        url = f"{ES_HOST}/{ES_INDEX}/_doc/{doc['id']}"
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
            print(f"❌ 索引失败: {doc['id']} - {response.status_code} - {response.text[:200]}")
            return False
    except Exception as e:
        print(f"❌ 索引错误: {doc['id']} - {e}")
        return False

def main():
    print("🚀 从 JSON 文件同步笔记到 Elasticsearch...\n")
    
    # 读取 JSON 文件（使用正确的文件）
    try:
        with open('/tmp/notes_fixed.json', 'r', encoding='utf-8') as f:
            lines = f.readlines()
    except Exception as e:
        print(f"❌ 无法读取 JSON 文件: {e}")
        return
    
    if not lines:
        print("❌ JSON 文件为空")
        return
    
    print(f"📋 找到 {len(lines)} 条笔记\n")
    
    success_count = 0
    for line in lines:
        if not line.strip():
            continue
        
        try:
            note = json.loads(line.strip())
            
            # 获取内容摘要
            content_summary = get_file_content(note['filename'])
            if not content_summary:
                content_summary = note['title']
            
            # 修复日期格式（如果包含 "December" 等）
            updated_at = note['updated_at']
            if 'December' in str(updated_at):
                # 修复日期格式：2025-12-26T08:December:48 -> 2025-12-26T08:50:23
                # 使用当前时间作为默认值
                from datetime import datetime
                updated_at = datetime.now().strftime("%Y-%m-%dT%H:%M:%S")
            
            # 创建 ES 文档
            doc = {
                "id": note['id'],
                "title": note['title'],
                "contentSummary": content_summary,
                "tags": [note['tag_name']] if note['tag_name'] else [],
                "authorName": note['author_name'],
                "viewCount": 0,
                "likeCount": 0,
                "favoriteCount": 0,
                "commentCount": 0,
                "updatedAt": updated_at
            }
            
            print(f"📄 处理笔记 ID {doc['id']}: {doc['title']}")
            
            # 索引到 ES
            if index_to_elasticsearch(doc):
                success_count += 1
            
            print()
            
        except Exception as e:
            print(f"❌ 处理失败: {e}")
            print()
    
    print(f"✅ 同步完成！成功: {success_count}/{len(lines)}")
    
    # 验证
    try:
        response = requests.get(f"{ES_HOST}/{ES_INDEX}/_count")
        if response.status_code == 200:
            count = response.json().get('count', 0)
            print(f"📊 Elasticsearch 中的笔记数量: {count}")
    except Exception as e:
        print(f"⚠️  无法验证: {e}")

if __name__ == "__main__":
    main()

