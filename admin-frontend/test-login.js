/**
 * 测试登录流程
 * 运行方式: node test-login.js
 */

import axios from 'axios'

const API_BASE = 'http://localhost:8080/api'

async function testLogin() {
  try {
    console.log('1. 测试登录接口...')
    const loginResponse = await axios.post(`${API_BASE}/v1/auth/login`, {
      email: 'admin@example.com',
      password: 'password'
    })
    
    console.log('✅ 登录成功')
    console.log('响应数据:', JSON.stringify(loginResponse.data, null, 2))
    
    const token = loginResponse.data.token
    if (!token) {
      console.error('❌ 响应中没有 token 字段')
      return
    }
    
    console.log('\n2. 测试获取用户信息...')
    const userResponse = await axios.get(`${API_BASE}/v1/auth/me`, {
      headers: {
        'Authorization': `Bearer ${token}`
      }
    })
    
    console.log('✅ 获取用户信息成功')
    console.log('用户信息:', JSON.stringify(userResponse.data, null, 2))
    
    if (userResponse.data.isAdmin === true) {
      console.log('\n✅ isAdmin 字段为 true，权限验证通过')
    } else {
      console.log('\n❌ isAdmin 字段不为 true，权限验证失败')
    }
    
  } catch (error) {
    console.error('❌ 测试失败:', error.message)
    if (error.response) {
      console.error('响应状态:', error.response.status)
      console.error('响应数据:', error.response.data)
    }
  }
}

testLogin()

