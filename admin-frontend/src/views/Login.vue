<template>
  <div class="login-container">
    <div class="login-box">
      <div class="login-logo">
        <el-icon :size="64"><Setting /></el-icon>
      </div>
      <div class="login-title">管理员后台</div>
      <el-form
        ref="formRef"
        :model="form"
        :rules="rules"
        @submit.prevent="handleSubmit"
        :validate-on-rule-change="false"
        class="login-form"
      >
        <el-form-item prop="identifier">
          <el-input
            v-model="form.identifier"
            placeholder="管理员邮箱 / 工号"
            size="default"
            clearable
            @keyup.enter="handleSubmit"
          />
        </el-form-item>
        <el-form-item prop="password">
          <el-input
            v-model="form.password"
            type="password"
            placeholder="密码"
            size="default"
            show-password
            clearable
            @keyup.enter="handleSubmit"
          />
        </el-form-item>
        <el-form-item>
          <el-button
            type="primary"
            :loading="loading"
            @click="handleSubmit"
            class="login-button"
          >
            {{ loading ? '正在验证权限…' : '进入' }}
          </el-button>
        </el-form-item>
      </el-form>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive } from 'vue'
import { ElMessageBox } from 'element-plus'
import { useAuth } from '@/hooks/useAuth'
import type { FormInstance, FormRules } from 'element-plus'
import { Setting } from '@element-plus/icons-vue'

const { handleLogin } = useAuth()

const formRef = ref<FormInstance>()
const loading = ref(false)

const form = reactive({
  identifier: '',
  password: ''
})

const rules: FormRules = {
  identifier: [
    { required: true, message: '请输入邮箱或学号', trigger: ['change', 'blur'] }
  ],
  password: [
    { required: true, message: '请输入密码', trigger: ['change', 'blur'] },
    { min: 6, message: '密码长度不能少于6位', trigger: ['change', 'blur'] }
  ]
}

const handleSubmit = async () => {
  if (!formRef.value) return
  
  // 先验证表单（Safari 兼容：不使用回调形式）
  try {
    await formRef.value.validate()
  } catch {
    // 验证失败，不继续
    return
  }
  
  loading.value = true
  try {
    // 判断是邮箱还是学号
    const identifier = form.identifier.trim()
    const password = form.password.trim()
    
    if (!identifier || !password) {
      ElMessageBox.alert('请输入邮箱或学号以及密码', '登录失败', {
        confirmButtonText: '确定',
        type: 'error',
        customClass: 'admin-error-message',
        center: true,
        showClose: true,
        closeOnClickModal: false,
        closeOnPressEscape: true
      })
      loading.value = false
      return
    }
    
    const isEmail = identifier.includes('@')
    const loginData: any = {
      password: password
    }
    
    if (isEmail) {
      loginData.email = identifier
    } else {
      loginData.studentNumber = identifier
    }
    
    // 调试日志（Safari 兼容）
    console.log('登录请求数据:', JSON.stringify(loginData))
    
    await handleLogin(loginData)
  } catch (error: any) {
    // 显示管理员专用错误提示（白底、黑边框、居中、手动关闭）
    const errorMessage = error?.message || '无管理员权限，或账号密码不正确'
    ElMessageBox.alert(errorMessage, '登录失败', {
      confirmButtonText: '确定',
      type: 'error',
      customClass: 'admin-error-message',
      center: true,
      showClose: true,
      closeOnClickModal: false,
      closeOnPressEscape: true
    })
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.login-container {
  display: flex;
  justify-content: center;
  align-items: center;
  height: 100vh;
  background: #ffffff;
}

.login-box {
  width: 320px;
  padding: 0;
}

.login-logo {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 80px;
  height: 80px;
  background: linear-gradient(135deg, #1e3a8a 0%, #3b82f6 100%);
  border-radius: 12px;
  color: #fff;
  margin: 0 auto 24px;
}

.login-title {
  text-align: center;
  font-size: 18px;
  letter-spacing: 0.08em;
  color: #1e293b;
  margin-bottom: 36px;
  font-weight: 600;
  text-transform: uppercase;
}

.login-form {
  margin: 0;
}

.login-form :deep(.el-form-item) {
  margin-bottom: 20px;
}

.login-form :deep(.el-form-item:last-child) {
  margin-bottom: 0;
}

.login-form :deep(.el-input__wrapper) {
  border-radius: 4px;
  box-shadow: 0 0 0 1px #e2e8f0 inset;
  transition: box-shadow 0.15s;
  background-color: #ffffff;
  height: 40px;
}

.login-form :deep(.el-input__wrapper:hover) {
  box-shadow: 0 0 0 1px #cbd5e1 inset;
}

.login-form :deep(.el-input.is-focus .el-input__wrapper) {
  box-shadow: 0 0 0 1px #3b82f6 inset;
}

.login-form :deep(.el-input__inner) {
  color: #1e293b;
  font-size: 14px;
  padding: 0 12px;
}

.login-form :deep(.el-input__inner::placeholder) {
  color: #94a3b8;
}

.login-button {
  width: 100%;
  height: 40px;
  font-size: 14px;
  font-weight: 500;
  border-radius: 8px;
  background: #3b82f6;
  border: none;
  transition: all 0.2s;
  color: #ffffff;
  margin-top: 8px;
  cursor: pointer;
}

.login-button:hover {
  background: #2563eb;
  transform: translateY(-1px);
}

.login-button:active {
  background: #1e40af;
  transform: translateY(0);
}

/* 自定义错误提示框样式 */
:deep(.admin-error-message) {
  background: #ffffff !important;
  border: 2px solid #000000 !important;
}

:deep(.admin-error-message .el-message-box__title) {
  color: #000000 !important;
  font-weight: 600;
}

:deep(.admin-error-message .el-message-box__message) {
  color: #000000 !important;
}

:deep(.admin-error-message .el-message-box__btns) {
  justify-content: center;
}

:deep(.admin-error-message .el-button--primary) {
  background-color: #3b82f6 !important;
  border-color: #3b82f6 !important;
  color: #ffffff !important;
}

:deep(.admin-error-message .el-button--primary:hover) {
  background-color: #2563eb !important;
  border-color: #2563eb !important;
}
</style>

