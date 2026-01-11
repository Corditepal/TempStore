/**
 * 前后端连通性测试脚本
 * 运行方式: node test-connection.js
 */

import axios from 'axios'

const API_BASE = 'http://localhost:8080/api'

// 测试用例
const tests = [
  {
    name: '测试后端服务是否运行',
    url: 'http://localhost:8080',
    method: 'GET',
    expectStatus: [200, 404] // 404 也算正常，说明服务在运行
  },
  {
    name: '测试 Swagger UI',
    url: 'http://localhost:8080/swagger-ui.html',
    method: 'GET',
    expectStatus: [200, 302]
  },
  {
    name: '测试 API 文档端点',
    url: `${API_BASE}/v3/api-docs`,
    method: 'GET',
    expectStatus: [200]
  },
  {
    name: '测试登录接口（无认证）',
    url: `${API_BASE}/v1/auth/login`,
    method: 'POST',
    data: {
      email: 'test@example.com',
      password: 'test123'
    },
    expectStatus: [200, 400, 401] // 可能返回错误，但说明接口存在
  },
  {
    name: '测试用户管理接口（需要认证）',
    url: `${API_BASE}/v1/admin/users`,
    method: 'GET',
    expectStatus: [401, 403] // 未认证应该返回 401/403
  }
]

async function runTest(test) {
  try {
    console.log(`\n[测试] ${test.name}`)
    console.log(`  URL: ${test.url}`)
    console.log(`  方法: ${test.method}`)
    
    const config = {
      method: test.method,
      url: test.url,
      timeout: 5000,
      validateStatus: () => true // 接受所有状态码
    }
    
    if (test.data) {
      config.data = test.data
      config.headers = { 'Content-Type': 'application/json' }
    }
    
    const response = await axios(config)
    const status = response.status
    
    console.log(`  状态码: ${status}`)
    
    if (test.expectStatus.includes(status)) {
      console.log(`  ✅ 通过 - 状态码符合预期`)
      if (response.data && typeof response.data === 'object') {
        console.log(`  响应: ${JSON.stringify(response.data).substring(0, 100)}...`)
      }
      return true
    } else {
      console.log(`  ❌ 失败 - 状态码 ${status} 不在预期范围内 [${test.expectStatus.join(', ')}]`)
      return false
    }
  } catch (error) {
    if (error.code === 'ECONNREFUSED') {
      console.log(`  ❌ 失败 - 无法连接到服务器（后端可能未运行）`)
    } else if (error.code === 'ETIMEDOUT') {
      console.log(`  ❌ 失败 - 请求超时`)
    } else {
      console.log(`  ❌ 失败 - ${error.message}`)
    }
    return false
  }
}

async function main() {
  console.log('='.repeat(60))
  console.log('前后端连通性测试')
  console.log('='.repeat(60))
  console.log(`后端地址: http://localhost:8080`)
  console.log(`API 基础路径: ${API_BASE}`)
  
  const results = []
  
  for (const test of tests) {
    const result = await runTest(test)
    results.push({ test: test.name, passed: result })
    await new Promise(resolve => setTimeout(resolve, 500)) // 延迟 500ms
  }
  
  console.log('\n' + '='.repeat(60))
  console.log('测试结果汇总')
  console.log('='.repeat(60))
  
  const passed = results.filter(r => r.passed).length
  const total = results.length
  
  results.forEach(r => {
    console.log(`${r.passed ? '✅' : '❌'} ${r.test}`)
  })
  
  console.log(`\n总计: ${passed}/${total} 通过`)
  
  if (passed === total) {
    console.log('\n🎉 所有测试通过！前后端连接正常。')
  } else if (passed === 0) {
    console.log('\n⚠️  所有测试失败，请检查：')
    console.log('  1. 后端服务是否运行在 http://localhost:8080')
    console.log('  2. 后端服务是否正常启动')
    console.log('  3. 防火墙或网络配置是否阻止连接')
  } else {
    console.log('\n⚠️  部分测试失败，请检查后端服务状态。')
  }
}

main().catch(console.error)

