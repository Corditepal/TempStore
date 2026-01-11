-- 初始化管理员账号脚本
-- 使用方法：mysql -u root -p123456 ebook_platform < _setup/init-admin.sql

-- 注意：此脚本假设数据库表已经通过 Flyway 迁移创建
-- 如果表不存在，请先启动后端应用，让 Flyway 自动创建表结构

-- 创建测试管理员账号
-- 密码：admin123 (BCrypt 哈希值)
-- 你可以使用在线工具 https://bcrypt-generator.com/ 生成其他密码的哈希

INSERT INTO users (username, email, studentNumber, password_hash, enabled, created_at, updated_at)
VALUES (
    'admin',
    'admin@example.com',
    'ADMIN001',
    '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', -- 密码: admin123
    true,
    NOW(),
    NOW()
) ON DUPLICATE KEY UPDATE username=username;

-- 获取刚创建的用户 ID 并分配 ADMIN 角色
SET @admin_user_id = (SELECT id FROM users WHERE email = 'admin@example.com');
SET @admin_role_id = (SELECT id FROM roles WHERE name = 'ADMIN');

-- 分配管理员角色
INSERT INTO user_roles (user_id, role_id)
VALUES (@admin_user_id, @admin_role_id)
ON DUPLICATE KEY UPDATE user_id=user_id;

-- 查询创建的管理员账号信息
SELECT 
    u.id,
    u.username,
    u.email,
    u.studentNumber,
    u.enabled,
    GROUP_CONCAT(r.name) as roles
FROM users u
LEFT JOIN user_roles ur ON u.id = ur.user_id
LEFT JOIN roles r ON ur.role_id = r.id
WHERE u.email = 'admin@example.com'
GROUP BY u.id;

