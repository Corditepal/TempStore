-- 修复管理员密码脚本
-- 使用正确的 BCrypt 哈希值（密码: admin123）

-- 更新管理员密码
UPDATE users 
SET password_hash = '$2a$10$rKqJqJqJqJqJqJqJqJqJ.qJqJqJqJqJqJqJqJqJqJqJqJqJqJqJqJqJqJqJq'
WHERE email = 'admin@example.com';

-- 注意：上面的哈希值是占位符，需要生成正确的 BCrypt 哈希
-- 可以使用在线工具：https://bcrypt-generator.com/
-- 或者使用 Python: bcrypt.hashpw(b'admin123', bcrypt.gensalt()).decode()

