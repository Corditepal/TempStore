-- 创建示例笔记数据
-- 使用方法：mysql -u root -p123456 ebook_platform < _setup/创建示例笔记.sql

-- 1. 创建标签（如果不存在）
INSERT IGNORE INTO tags (id, name) VALUES (1, '技术分享');
INSERT IGNORE INTO tags (id, name) VALUES (2, '学习笔记');
INSERT IGNORE INTO tags (id, name) VALUES (3, '生活随笔');

-- 2. 创建笔记空间（使用 admin 用户，id=1）
INSERT INTO note_spaces (name, user_id, tag_id, created_at, updated_at)
VALUES ('我的技术空间', 1, 1, NOW(), NOW())
ON DUPLICATE KEY UPDATE name = name;

-- 获取刚创建的笔记空间 ID（如果已存在则获取现有 ID）
SET @space_id = (SELECT id FROM note_spaces WHERE name = '我的技术空间' AND user_id = 1 LIMIT 1);

-- 3. 创建笔记本
INSERT INTO notebooks (name, space_id, tag_id, created_at, updated_at)
VALUES ('Vue 3 学习笔记', @space_id, 1, NOW(), NOW())
ON DUPLICATE KEY UPDATE name = name;

-- 获取刚创建的笔记本 ID（如果已存在则获取现有 ID）
SET @notebook_id = (SELECT id FROM notebooks WHERE name = 'Vue 3 学习笔记' AND space_id = @space_id LIMIT 1);

-- 4. 创建示例笔记
INSERT INTO notes (title, filename, notebook_id, file_type, created_at, updated_at)
VALUES (
    'Vue 3 组合式 API 入门指南',
    'vue3-composition-api-guide.md',
    @notebook_id,
    'MD',
    NOW(),
    NOW()
);

-- 5. 再创建一条示例笔记
INSERT INTO notes (title, filename, notebook_id, file_type, created_at, updated_at)
VALUES (
    'Element Plus 组件使用技巧',
    'element-plus-tips.md',
    @notebook_id,
    'MD',
    NOW(),
    NOW()
);

-- 6. 验证插入结果
SELECT 
    n.id AS note_id,
    n.title,
    n.filename,
    n.file_type,
    nb.name AS notebook_name,
    ns.name AS space_name,
    u.username AS author,
    n.created_at
FROM notes n
JOIN notebooks nb ON n.notebook_id = nb.id
JOIN note_spaces ns ON nb.space_id = ns.id
JOIN users u ON ns.user_id = u.id
ORDER BY n.id DESC
LIMIT 5;

