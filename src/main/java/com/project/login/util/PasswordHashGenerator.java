package com.project.login.util;

import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Component;

/**
 * 临时工具类：用于生成 BCrypt 密码哈希
 * 使用方法：在 Controller 中调用生成哈希，然后更新数据库
 */
@Component
public class PasswordHashGenerator {
    
    private final BCryptPasswordEncoder encoder = new BCryptPasswordEncoder();
    
    /**
     * 生成密码的 BCrypt 哈希
     * @param password 明文密码
     * @return BCrypt 哈希值
     */
    public String generateHash(String password) {
        return encoder.encode(password);
    }
    
    /**
     * 验证密码是否匹配
     * @param rawPassword 明文密码
     * @param encodedPassword BCrypt 哈希值
     * @return 是否匹配
     */
    public boolean matches(String rawPassword, String encodedPassword) {
        return encoder.matches(rawPassword, encodedPassword);
    }
}

