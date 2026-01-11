-- 更新管理员密码为 admin123
-- 注意：这个哈希值需要从后端应用生成，或者使用在线工具 https://bcrypt-generator.com/

-- 方法1：使用后端应用生成（推荐）
-- 1. 重启后端应用（让新添加的 /api/v1/auth/dev/generate-hash 端点生效）
-- 2. 调用：curl -X POST http://localhost:8080/api/v1/auth/dev/generate-hash -H "Content-Type: application/json" -d '{"password":"admin123"}'
-- 3. 复制返回的 bcryptHash 值
-- 4. 运行下面的 UPDATE 语句

-- 方法2：使用在线工具
-- 访问 https://bcrypt-generator.com/
-- 输入密码：admin123
-- Rounds：10
-- 复制生成的哈希值

-- 更新密码（将 YOUR_BCRYPT_HASH 替换为实际生成的哈希值）
UPDATE users 
SET password_hash = 'YOUR_BCRYPT_HASH'
WHERE email = 'admin@example.com';

-- 验证更新
SELECT 
    u.id,
    u.username,
    u.email,
    u.studentNumber,
    LEFT(u.password_hash, 30) as hash_preview
FROM users u
WHERE u.email = 'admin@example.com';

