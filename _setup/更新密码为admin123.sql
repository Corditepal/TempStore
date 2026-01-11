-- 更新管理员密码为 admin123
-- 使用方法：mysql -u root -p123456 ebook_platform < _setup/更新密码为admin123.sql

-- 注意：需要先使用后端应用生成正确的 BCrypt 哈希
-- 或者使用在线工具：https://bcrypt-generator.com/
-- 输入密码：admin123
-- Rounds：10
-- 复制生成的哈希值

-- 更新密码（将 YOUR_BCRYPT_HASH 替换为实际生成的哈希值）
-- 示例哈希（请替换为实际生成的）：
-- $2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy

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

