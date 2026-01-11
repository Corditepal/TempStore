# Element Plus 组件使用技巧

## 简介

Element Plus 是基于 Vue 3 的组件库，提供了丰富的 UI 组件，帮助快速构建现代化的管理后台。

## 常用组件

### 1. 表格（Table）

Element Plus 的表格组件功能强大，支持排序、筛选、分页等。

```vue
<template>
  <el-table :data="tableData" style="width: 100%">
    <el-table-column prop="date" label="日期" width="180" />
    <el-table-column prop="name" label="姓名" width="180" />
    <el-table-column prop="address" label="地址" />
  </el-table>
</template>

<script setup>
import { ref } from 'vue'

const tableData = ref([
  {
    date: '2025-12-26',
    name: '张三',
    address: '北京市'
  }
])
</script>
```

### 2. 表单（Form）

表单组件支持验证、自定义规则等功能。

```vue
<template>
  <el-form :model="form" :rules="rules" ref="formRef">
    <el-form-item label="用户名" prop="username">
      <el-input v-model="form.username" />
    </el-form-item>
    <el-form-item>
      <el-button type="primary" @click="submitForm">提交</el-button>
    </el-form-item>
  </el-form>
</template>

<script setup>
import { ref, reactive } from 'vue'

const formRef = ref()
const form = reactive({
  username: ''
})

const rules = {
  username: [
    { required: true, message: '请输入用户名', trigger: 'blur' }
  ]
}

const submitForm = () => {
  formRef.value.validate((valid) => {
    if (valid) {
      console.log('提交成功')
    }
  })
}
</script>
```

### 3. 对话框（Dialog）

对话框用于显示重要信息或收集用户输入。

```vue
<template>
  <el-button @click="dialogVisible = true">打开对话框</el-button>
  
  <el-dialog v-model="dialogVisible" title="提示">
    <span>这是一段信息</span>
    <template #footer>
      <el-button @click="dialogVisible = false">取消</el-button>
      <el-button type="primary" @click="dialogVisible = false">确定</el-button>
    </template>
  </el-dialog>
</template>

<script setup>
import { ref } from 'vue'

const dialogVisible = ref(false)
</script>
```

## 样式定制

### 使用 CSS 变量

Element Plus 支持通过 CSS 变量定制主题色。

```css
:root {
  --el-color-primary: #3b82f6;
  --el-color-success: #67c23a;
  --el-color-warning: #e6a23c;
  --el-color-danger: #f56c6c;
}
```

### 深度选择器

使用 `:deep()` 修改组件内部样式。

```vue
<style scoped>
.my-form :deep(.el-input__inner) {
  border-radius: 8px;
}
</style>
```

## 性能优化

### 1. 按需引入

只引入需要的组件，减少打包体积。

```javascript
import { ElButton, ElTable } from 'element-plus'
import 'element-plus/dist/index.css'
```

### 2. 虚拟滚动

对于大量数据的表格，使用虚拟滚动提升性能。

```vue
<el-table
  :data="tableData"
  height="400"
  :virtual-scroll="true"
>
  <!-- 列定义 -->
</el-table>
```

## 常见问题

### 1. 表单验证不触发

确保 `el-form-item` 的 `prop` 属性与表单数据的键名一致。

### 2. 样式不生效

检查是否正确引入了 Element Plus 的样式文件。

### 3. 图标不显示

确保安装了 `@element-plus/icons-vue` 并正确注册。

```javascript
import * as ElementPlusIconsVue from '@element-plus/icons-vue'

for (const [key, component] of Object.entries(ElementPlusIconsVue)) {
  app.component(key, component)
}
```

## 最佳实践

1. **统一组件使用规范**：建立团队组件使用规范
2. **封装业务组件**：基于 Element Plus 封装业务组件
3. **合理使用插槽**：充分利用组件的插槽功能
4. **注意响应式**：确保数据绑定正确

## 总结

Element Plus 提供了丰富的组件和良好的 TypeScript 支持，是构建 Vue 3 管理后台的优秀选择。

---

*创建时间：2025-12-26*
*作者：admin*

