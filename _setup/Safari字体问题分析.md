# Safari 字体偏小问题分析

## 问题描述

在 Safari 浏览器中显示的字体比在其他浏览器（如 Chrome）中要小。

## 当前代码状态

### 1. 全局字体设置

```css
body {
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'PingFang SC', 'Hiragino Sans GB',
    'Microsoft YaHei', 'Helvetica Neue', Helvetica, Arial, sans-serif;
  -webkit-font-smoothing: antialiased;
  -moz-osx-font-smoothing: grayscale;
  /* 注意：没有设置 font-size */
}
```

### 2. 字体大小使用情况

- 大部分组件使用固定的 `px` 单位：
  - 表格：`14px`
  - 表头：`13px`
  - 标题：`20px - 24px`
  - 正文：`14px`
  - 小字：`12px - 13px`

## Safari 字体偏小的可能原因

### 1. **浏览器默认字体大小差异**

- **Chrome/Edge**：默认 `html` 字体大小为 `16px`
- **Safari**：默认 `html` 字体大小也为 `16px`，但可能受系统设置影响

### 2. **系统字体设置影响**

macOS 系统设置中的"显示"设置可能影响 Safari：
- **系统偏好设置 > 显示器 > 分辨率**
- **系统偏好设置 > 辅助功能 > 显示 > 文本大小**

如果系统设置了较大的文本大小，Safari 可能会相应调整，但如果没有设置，可能使用默认值。

### 3. **字体渲染引擎差异**

Safari 使用 WebKit 渲染引擎，与其他浏览器（Chrome 使用 Blink）在字体渲染上有差异：
- **字体平滑算法**：虽然设置了 `-webkit-font-smoothing: antialiased`，但 Safari 的渲染效果可能不同
- **字体度量**：不同字体的 x-height（x 高度）和视觉大小可能不同

### 4. **字体回退机制**

当使用系统字体栈时：
- Safari 可能选择了 `-apple-system`（SF Pro）
- Chrome 可能选择了 `BlinkMacSystemFont` 或其他字体
- 不同字体的**视觉大小**（visual size）可能不同，即使设置了相同的 `font-size`

### 5. **浏览器缩放级别**

- Safari 可能有不同的默认缩放级别
- 检查方法：Safari > 显示 > 实际大小（Cmd+0）

### 6. **Retina 显示器影响**

在 Retina 显示器上：
- Safari 可能使用不同的像素密度计算
- 高 DPI 屏幕上的字体渲染可能看起来更小

### 7. **CSS 单位问题**

当前代码使用 `px` 单位，这是绝对单位，理论上应该在不同浏览器中显示相同。但如果：
- 浏览器对 `px` 的解释不同
- 系统 DPI 设置不同
- 浏览器缩放级别不同

都可能导致视觉差异。

## 诊断步骤

### 1. 检查浏览器缩放

在 Safari 中：
- 按 `Cmd + 0` 重置缩放
- 检查是否设置为 100%

### 2. 检查系统字体设置

macOS：
- 系统偏好设置 > 显示器 > 分辨率
- 系统偏好设置 > 辅助功能 > 显示 > 文本大小

### 3. 检查实际渲染的字体大小

在 Safari Web 检查器中：
- 选择元素
- 查看 Computed 样式中的 `font-size`
- 对比 Chrome 中相同元素的 `font-size`

### 4. 检查字体族

在 Safari Web 检查器中：
- 查看 Computed 样式中的 `font-family`
- 确认实际使用的字体

## 可能的解决方案（暂不实施）

### 方案 1：设置根字体大小

```css
html {
  font-size: 16px; /* 明确设置 */
}

body {
  font-size: 14px; /* 设置基础字体大小 */
}
```

### 方案 2：使用 rem 单位

将部分 `px` 改为 `rem`：
- `14px` → `0.875rem` (14/16)
- `13px` → `0.8125rem` (13/16)
- `24px` → `1.5rem` (24/16)

### 方案 3：Safari 特定样式

```css
@supports (-webkit-appearance: none) {
  /* Safari 特定样式 */
  body {
    font-size: 15px; /* 稍微增大 */
  }
}
```

### 方案 4：使用 viewport 单位

```css
body {
  font-size: calc(14px + 0.2vw); /* 响应式字体 */
}
```

### 方案 5：明确指定字体

```css
body {
  font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "SF Pro Display", sans-serif;
  font-size: 14px;
}
```

## 建议

1. **先诊断**：使用 Web 检查器对比 Safari 和 Chrome 的实际渲染值
2. **检查系统设置**：确认 macOS 的显示和字体设置
3. **测试不同设备**：在不同 Mac 设备上测试
4. **考虑用户偏好**：如果差异不大，可能不需要修复

## 参考

- [Safari 字体渲染差异](https://webkit.org/blog/3709/using-the-system-font-in-web-content/)
- [CSS 字体大小单位](https://developer.mozilla.org/en-US/docs/Web/CSS/font-size)
- [WebKit 字体渲染](https://webkit.org/blog/10298/)

