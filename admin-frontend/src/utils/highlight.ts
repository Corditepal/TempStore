/**
 * 修复编码（latin1 编码的 UTF-8 字节序列）
 */
function fixEncoding(text: string): string {
  if (!text || typeof text !== 'string') return text
  
  // 检查是否包含乱码特征字符
  if (!text.includes('ç') && !text.includes('å') && !text.includes('ä') && !text.includes('„')) {
    return text
  }
  
  try {
    // 将字符串转换为字节序列
    const bytes: number[] = []
    for (let i = 0; i < text.length; i++) {
      const code = text.charCodeAt(i)
      // 如果字符码在 0-255 范围内，直接使用
      if (code <= 255) {
        bytes.push(code)
      } else {
        // 对于超出范围的字符（如 8222），可能是 Unicode 字符被错误解析
        // 尝试提取低 8 位作为字节
        const byte = code & 0xFF
        bytes.push(byte)
      }
    }
    
    // 使用 TextDecoder 将字节序列解码为 UTF-8
    const decoder = new TextDecoder('utf-8')
    const fixed = decoder.decode(new Uint8Array(bytes))
    
    // 验证修复是否成功（检查是否还包含乱码字符）
    if (!fixed.includes('ç') && !fixed.includes('å') && !fixed.includes('ä')) {
      return fixed
    }
    
    // 如果修复后仍有乱码，返回原文本
    return text
  } catch (e) {
    console.warn('编码修复失败:', e)
    return text
  }
}

/**
 * 高亮关键词
 */
export const highlightKeyword = (text: string, keyword: string): string => {
  if (!keyword || !text) return text
  
  // 先修复编码
  const fixedText = fixEncoding(String(text))
  const keywordStr = String(keyword)
  
  const regex = new RegExp(`(${keywordStr})`, 'gi')
  return fixedText.replace(regex, '<mark>$1</mark>')
}

/**
 * 高亮多个关键词
 */
export const highlightKeywords = (text: string, keywords: string[]): string => {
  if (!keywords || keywords.length === 0 || !text) return text
  
  let result = text
  keywords.forEach(keyword => {
    const regex = new RegExp(`(${keyword})`, 'gi')
    result = result.replace(regex, '<mark>$1</mark>')
  })
  
  return result
}

