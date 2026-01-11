#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
验证 Elasticsearch 反序列化前后结果的正确性

功能：
1. 直接从 Elasticsearch 查询原始数据
2. 通过后端 API 查询（经过 ElasticsearchClient 反序列化）
3. 对比两者的结果，检测编码问题
"""
import requests
import json
import sys
from urllib.parse import quote

# 配置
BACKEND_URL = "http://localhost:8080"
ADMIN_EMAIL = "admin@example.com"
ADMIN_PASSWORD = "admin123"

# Elasticsearch 配置
ES_HOST = "localhost"
ES_PORT = 9200
ES_INDEX = "notes"

# 测试关键词
TEST_KEYWORDS = ["vue", "Vue", "组合", "API", "Element"]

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
        
        if "token" in data:
            return data["token"]
        elif data.get("code") == 200:
            return data.get("data", {}).get("token")
        else:
            print(f"❌ 登录失败: {data.get('message')}")
            return None
    except Exception as e:
        print(f"❌ 获取 token 失败: {e}")
        return None

def query_elasticsearch_direct(keyword):
    """直接从 Elasticsearch 查询原始数据"""
    try:
        url = f"http://{ES_HOST}:{ES_PORT}/{ES_INDEX}/_search"
        query = {
            "query": {
                "multi_match": {
                    "query": keyword,
                    "fields": ["title^2", "contentSummary"]
                }
            },
            "size": 5
        }
        
        response = requests.post(
            url,
            json=query,
            headers={"Content-Type": "application/json"},
            timeout=10
        )
        response.raise_for_status()
        return response.json()
    except Exception as e:
        print(f"❌ Elasticsearch 查询失败: {e}")
        return None

def query_backend_api(keyword, token):
    """通过后端 API 查询（经过 ElasticsearchClient 反序列化）"""
    try:
        response = requests.post(
            f"{BACKEND_URL}/api/v1/admin/search/notes",
            json={"keyword": keyword},
            headers={
                "Content-Type": "application/json",
                "Authorization": f"Bearer {token}"
            },
            timeout=10
        )
        response.raise_for_status()
        data = response.json()
        
        if data.get("code") == 200:
            return data.get("data", [])
        else:
            print(f"❌ API 查询失败: {data.get('message')}")
            return None
    except Exception as e:
        print(f"❌ API 查询失败: {e}")
        return None

def decode_unicode_escape(text):
    """解码 Unicode 转义序列"""
    if not text:
        return text
    try:
        # JSON 解析会自动处理 Unicode 转义序列
        return json.loads(f'"{text}"')
    except:
        return text

def extract_title_from_es_hit(hit):
    """从 Elasticsearch hit 中提取标题"""
    source = hit.get("_source", {})
    title = source.get("title", "")
    
    # 如果标题包含 Unicode 转义序列，解码它
    if "\\u" in title:
        title = decode_unicode_escape(title)
    
    return title

def compare_results(es_data, api_data, keyword):
    """对比 Elasticsearch 原始数据和 API 返回的数据"""
    print(f"\n{'='*60}")
    print(f"关键词: {keyword}")
    print(f"{'='*60}")
    
    # 提取 Elasticsearch 结果
    es_hits = es_data.get("hits", {}).get("hits", [])
    es_titles = [extract_title_from_es_hit(hit) for hit in es_hits]
    
    # 提取 API 结果
    api_titles = [item.get("title", "") for item in (api_data or [])]
    
    print(f"\n📊 结果数量对比:")
    print(f"  Elasticsearch: {len(es_titles)} 条")
    print(f"  后端 API:      {len(api_titles)} 条")
    
    # 对比标题
    print(f"\n📝 标题对比（详细）:")
    max_len = max(len(es_titles), len(api_titles))
    
    issues = []
    for i in range(max_len):
        es_title = es_titles[i] if i < len(es_titles) else "(无)"
        api_title = api_titles[i] if i < len(api_titles) else "(无)"
        
        # 检查是否有乱码特征
        has_garbled = False
        garbled_chars = []
        if api_title and api_title != "(无)":
            garbled_patterns = ["ç", "å", "ä", "„", "\u001e", "\u0014"]
            for pattern in garbled_patterns:
                if pattern in api_title:
                    has_garbled = True
                    garbled_chars.append(pattern)
                    break
        
        # 字符串完全匹配检查
        string_match = (es_title == api_title)
        
        # 字节级匹配检查
        byte_match = False
        if es_title != "(无)" and api_title != "(无)":
            try:
                es_bytes = es_title.encode('utf-8')
                api_bytes = api_title.encode('utf-8')
                byte_match = (es_bytes == api_bytes)
            except:
                pass
        
        status = "✅" if string_match and not has_garbled else "❌"
        
        print(f"\n  结果 {i+1}:")
        print(f"    ES 原始:  {es_title}")
        print(f"    API 返回: {api_title}")
        print(f"    字符串匹配: {'✅' if string_match else '❌'}")
        
        # 字节级详细对比
        if es_title != "(无)" and api_title != "(无)":
            try:
                es_bytes = es_title.encode('utf-8')
                api_bytes = api_title.encode('utf-8')
                print(f"    字节匹配: {'✅' if byte_match else '❌'}")
                
                if not byte_match:
                    print(f"    ES 字节 (UTF-8):  {list(es_bytes)}")
                    print(f"    API 字节 (UTF-8): {list(api_bytes)}")
                    
                    # 检查字符码
                    print(f"    ES 字符码:  {[ord(c) for c in es_title[:20]]}")
                    print(f"    API 字符码: {[ord(c) for c in api_title[:20]]}")
            except Exception as e:
                print(f"    字节对比失败: {e}")
        
        # JSON 序列化测试（模拟前端接收）
        try:
            es_json = json.dumps(es_title, ensure_ascii=False)
            api_json = json.dumps(api_title, ensure_ascii=False)
            print(f"    JSON 序列化:")
            print(f"      ES:  {es_json[:50]}...")
            print(f"      API: {api_json[:50]}...")
        except:
            pass
        
        if not string_match or has_garbled:
            print(f"    {status} 不匹配或存在乱码")
            if has_garbled:
                print(f"    乱码特征: {garbled_chars}")
            
            issues.append({
                "index": i + 1,
                "es_title": es_title,
                "api_title": api_title,
                "garbled": has_garbled,
                "string_match": string_match,
                "byte_match": byte_match
            })
        else:
            print(f"    {status} 完全匹配")
    
    return issues

def analyze_encoding_issue(issues):
    """分析编码问题"""
    if not issues:
        print(f"\n✅ 所有结果都正确，没有发现编码问题！")
        print(f"\n💡 说明:")
        print(f"  - Elasticsearch 原始数据和后端 API 返回的数据完全一致")
        print(f"  - 反序列化过程正常，没有编码问题")
        print(f"  - 如果前端仍然显示乱码，问题可能出现在:")
        print(f"    1. 前端接收 HTTP 响应时的编码处理")
        print(f"    2. 浏览器解析 JSON 时的编码问题（特别是 Safari）")
        print(f"    3. 前端显示时的编码问题")
        return
    
    print(f"\n⚠️  发现 {len(issues)} 个问题:")
    for issue in issues:
        print(f"\n  问题 {issue['index']}:")
        print(f"    ES 原始标题:  {issue['es_title']}")
        print(f"    API 返回标题: {issue['api_title']}")
        
        if issue['garbled']:
            print(f"    ❌ 存在乱码特征字符")
            
            # 尝试分析乱码原因
            es_title = issue['es_title']
            api_title = issue['api_title']
            
            # 检查是否是 UTF-8 字节被当作 latin1 解析
            try:
                # 将 API 标题按 latin1 编码为字节，然后按 UTF-8 解码
                fixed = api_title.encode('latin1').decode('utf-8')
                if fixed == es_title:
                    print(f"    💡 原因: UTF-8 字节被错误解析为 latin1")
                    print(f"    ✅ 修复后: {fixed}")
            except:
                pass
        
        if not issue['string_match']:
            print(f"    ❌ 字符串不匹配")
        
        if not issue.get('byte_match', True):
            print(f"    ❌ 字节序列不匹配")

def main():
    print("=" * 60)
    print("Elasticsearch 反序列化正确性验证")
    print("=" * 60)
    print()
    
    # 1. 获取认证 token
    print("🔐 步骤 1: 获取管理员认证 token...")
    token = get_auth_token()
    if not token:
        print("❌ 无法获取认证 token，退出")
        return
    print(f"✅ Token 获取成功\n")
    
    # 2. 对每个关键词进行测试
    all_issues = []
    
    for keyword in TEST_KEYWORDS:
        print(f"\n🔍 测试关键词: {keyword}")
        
        # 查询 Elasticsearch 原始数据
        print(f"  📡 查询 Elasticsearch 原始数据...")
        es_data = query_elasticsearch_direct(keyword)
        if not es_data:
            print(f"  ❌ Elasticsearch 查询失败，跳过")
            continue
        
        # 查询后端 API
        print(f"  📡 查询后端 API...")
        api_data = query_backend_api(keyword, token)
        if api_data is None:
            print(f"  ❌ API 查询失败，跳过")
            continue
        
        # 对比结果
        issues = compare_results(es_data, api_data, keyword)
        all_issues.extend(issues)
    
    # 3. 总结分析
    print(f"\n{'='*60}")
    print("总结分析")
    print(f"{'='*60}")
    
    analyze_encoding_issue(all_issues)
    
    if all_issues:
        print(f"\n💡 建议:")
        print(f"  1. 检查 ElasticsearchConfig 中的 JacksonJsonpMapper 配置")
        print(f"  2. 确保使用正确配置的 ObjectMapper")
        print(f"  3. 参考: _setup/乱码问题详细分析.md")
    else:
        print(f"\n✅ 所有测试通过，没有发现编码问题！")
        print(f"\n📋 验证结论:")
        print(f"  ✅ Elasticsearch 原始数据正确")
        print(f"  ✅ 后端 API 反序列化正确")
        print(f"  ✅ 数据在传输过程中没有损坏")
        print(f"\n🔍 如果前端仍然显示乱码，请检查:")
        print(f"  1. 前端 HTTP 请求/响应的编码设置")
        print(f"  2. 浏览器（特别是 Safari）的 JSON 解析")
        print(f"  3. 前端代码中的字符串处理")
        print(f"  4. 查看浏览器开发者工具中的 Network 标签，检查响应头")
    
    print(f"\n{'='*60}")
    print("验证完成")
    print(f"{'='*60}")

if __name__ == "__main__":
    main()

