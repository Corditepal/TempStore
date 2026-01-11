# 修复 CORS 问题说明

## 问题描述

前端运行在 `http://localhost:3000`，后端运行在 `http://localhost:8080`，浏览器阻止了跨域请求。

错误信息：
```
Access to fetch at 'http://localhost:8080/api/v1/auth/login' from origin 'http://localhost:3000' 
has been blocked by CORS policy: Response to preflight request doesn't pass access control check: 
No 'Access-Control-Allow-Origin' header is present on the requested resource.
```

## 问题原因

1. **CORS 配置只允许了 `http://localhost:8081`**
   - 前端实际运行在 `http://localhost:3000`
   - 需要添加 `http://localhost:3000` 到允许列表

2. **Spring Security 未启用 CORS**
   - 即使有 CORS 配置，Spring Security 也可能拦截 CORS 预检请求
   - 需要在 SecurityConfig 中启用 CORS

## 修复内容

### 1. 更新 CorsConfig.java

**修改前：**
```java
.allowedOrigins("http://localhost:8081")
```

**修改后：**
```java
.allowedOrigins("http://localhost:3000", "http://localhost:8081")
.allowedMethods("GET", "POST", "PUT", "DELETE", "OPTIONS", "PATCH")
.maxAge(3600)
```

### 2. 更新 SecurityConfig.java

**添加：**
```java
.cors(cors -> cors.configure(http)) // 启用 CORS
```

## 下一步

1. **重新编译后端**（已完成）
2. **重启后端服务**（让 CORS 配置生效）
3. **测试前端登录**

## 验证方法

重启后端后，在浏览器控制台运行：

```javascript
fetch('http://localhost:8080/api/v1/auth/login', {
  method: 'POST',
  headers: {'Content-Type': 'application/json'},
  body: JSON.stringify({email: 'admin@example.com', password: 'password'})
})
.then(r => r.json())
.then(data => console.log('登录成功:', data))
```

如果不再出现 CORS 错误，说明修复成功。

