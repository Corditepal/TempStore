# Vue 3 组合式 API 入门指南

## 简介

Vue 3 引入了组合式 API（Composition API），这是一种新的编写组件的方式，提供了更好的逻辑复用和代码组织能力。

## 核心概念

### 1. setup() 函数

`setup()` 是组合式 API 的入口点，它在组件创建之前执行。

```javascript
import { ref, reactive } from 'vue'

export default {
  setup() {
    const count = ref(0)
    const state = reactive({
      name: 'Vue 3',
      version: '3.0'
    })
    
    return {
      count,
      state
    }
  }
}
```

### 2. 响应式数据

#### ref()
用于创建基本类型的响应式数据。

```javascript
import { ref } from 'vue'

const count = ref(0)
console.log(count.value) // 0
count.value++
console.log(count.value) // 1
```

#### reactive()
用于创建对象的响应式数据。

```javascript
import { reactive } from 'vue'

const state = reactive({
  count: 0,
  name: 'Vue 3'
})
```

### 3. 计算属性

使用 `computed()` 创建计算属性。

```javascript
import { ref, computed } from 'vue'

const count = ref(0)
const doubleCount = computed(() => count.value * 2)
```

### 4. 监听器

使用 `watch()` 或 `watchEffect()` 监听数据变化。

```javascript
import { ref, watch } from 'vue'

const count = ref(0)

watch(count, (newVal, oldVal) => {
  console.log(`count 从 ${oldVal} 变为 ${newVal}`)
})
```

## 生命周期钩子

组合式 API 提供了对应的生命周期钩子：

- `onBeforeMount`
- `onMounted`
- `onBeforeUpdate`
- `onUpdated`
- `onBeforeUnmount`
- `onUnmounted`

```javascript
import { onMounted, onUnmounted } from 'vue'

export default {
  setup() {
    onMounted(() => {
      console.log('组件已挂载')
    })
    
    onUnmounted(() => {
      console.log('组件即将卸载')
    })
  }
}
```

## 组合式函数（Composables）

组合式函数是使用组合式 API 封装的可复用逻辑。

```javascript
// useCounter.js
import { ref } from 'vue'

export function useCounter(initialValue = 0) {
  const count = ref(initialValue)
  
  const increment = () => {
    count.value++
  }
  
  const decrement = () => {
    count.value--
  }
  
  return {
    count,
    increment,
    decrement
  }
}
```

使用：

```javascript
import { useCounter } from './useCounter'

export default {
  setup() {
    const { count, increment, decrement } = useCounter(10)
    
    return {
      count,
      increment,
      decrement
    }
  }
}
```

## 与选项式 API 的对比

| 特性 | 选项式 API | 组合式 API |
|------|-----------|-----------|
| 代码组织 | 按选项分组 | 按功能分组 |
| 逻辑复用 | Mixins | Composables |
| TypeScript 支持 | 一般 | 更好 |
| 学习曲线 | 平缓 | 稍陡 |

## 最佳实践

1. **使用 `<script setup>` 语法糖**：更简洁的写法
2. **合理使用 ref 和 reactive**：基本类型用 ref，对象用 reactive
3. **提取组合式函数**：将复杂逻辑提取为可复用的函数
4. **保持响应式**：注意解构可能丢失响应式

## 总结

组合式 API 提供了更灵活和强大的方式来组织 Vue 组件代码，特别适合大型项目和需要逻辑复用的场景。

---

*创建时间：2025-12-26*
*作者：admin*

