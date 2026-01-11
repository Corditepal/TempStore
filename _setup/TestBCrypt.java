import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;

public class TestBCrypt {
    public static void main(String[] args) {
        BCryptPasswordEncoder encoder = new BCryptPasswordEncoder();
        
        // 生成 admin123 的哈希
        String password = "admin123";
        String hash = encoder.encode(password);
        System.out.println("密码: " + password);
        System.out.println("BCrypt 哈希: " + hash);
        
        // 验证
        boolean matches = encoder.matches(password, hash);
        System.out.println("验证结果: " + matches);
        
        // 测试数据库中的哈希
        String dbHash = "$2a$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi";
        System.out.println("\n测试数据库中的哈希:");
        System.out.println("哈希值: " + dbHash);
        System.out.println("验证 admin123: " + encoder.matches("admin123", dbHash));
        System.out.println("验证 password: " + encoder.matches("password", dbHash));
    }
}

