# 生成 BCrypt 密码哈希

## 问题诊断

测试登录接口返回"密码错误"，说明：
- ✅ 后端服务运行正常
- ✅ 数据库连接正常
- ❌ 密码哈希不匹配

## 解决方案

### 方法 1：使用在线工具生成（推荐）

访问：https://bcrypt-generator.com/

输入密码：`admin123`
选择 rounds：`10`
点击生成，复制哈希值

### 方法 2：使用 Python 生成

```bash
pip3 install bcrypt
python3 -c "import bcrypt; print(bcrypt.hashpw(b'admin123', bcrypt.gensalt()).decode())"
```

### 方法 3：使用 Java 后端生成

创建一个临时测试类，使用 Spring Security 的 BCryptPasswordEncoder 生成。

## 更新数据库

生成正确的哈希后，运行：

```sql
UPDATE users 
SET password_hash = '生成的BCrypt哈希值'
WHERE email = 'admin@example.com';
```

## 验证

更新后测试登录：
```bash
curl -X POST http://localhost:8080/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@example.com","password":"admin123"}'
```

应该返回 token 而不是错误。

