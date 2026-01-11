#!/bin/bash
# 使用 MySQL 命令行工具导出数据，然后同步到 Elasticsearch

# 导出笔记数据为 JSON
mysql -u root -p123456 ebook_platform -e "
SELECT 
    JSON_OBJECT(
        'id', n.id,
        'title', n.title,
        'filename', n.filename,
        'updated_at', DATE_FORMAT(n.updated_at, '%Y-%m-%dT%H:%M:%S'),
        'author_name', u.username,
        'tag_name', t.name
    ) as note_json
FROM notes n
JOIN notebooks nb ON n.notebook_id = nb.id
JOIN note_spaces ns ON nb.space_id = ns.id
JOIN users u ON ns.user_id = u.id
JOIN tags t ON ns.tag_id = t.id
ORDER BY n.id
" --skip-column-names > /tmp/notes_export.json

# 使用 Python 处理并同步
python3 << 'PYTHON_SCRIPT'
import json
import requests
import sys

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
    except:
        pass
    return ""

# 读取导出的 JSON
with open('/tmp/notes_export.json', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for line in lines:
    if not line.strip():
        continue
    try:
        note = json.loads(line)
        
        # 创建 ES 文档
        content_summary = get_file_content(note['filename'])
        if not content_summary:
            content_summary = note['title']
        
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
            "updatedAt": note['updated_at']
        }
        
        # 索引到 ES
        url = f"{ES_HOST}/{ES_INDEX}/_doc/{doc['id']}"
        json_str = json.dumps(doc, ensure_ascii=False)
        response = requests.put(
            url,
            data=json_str.encode('utf-8'),
            headers={"Content-Type": "application/json; charset=utf-8"}
        )
        
        if response.status_code in [200, 201]:
            print(f"✅ 索引成功: {doc['id']} - {doc['title']}")
        else:
            print(f"❌ 索引失败: {doc['id']} - {response.status_code}")
    except Exception as e:
        print(f"❌ 处理失败: {e}")

print("✅ 同步完成！")
PYTHON_SCRIPT

