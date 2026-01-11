export const commentSchema = {
  columns: [
    { prop: 'id', label: 'ID', width: 80 },
    { prop: 'content', label: '内容', minWidth: 200, showOverflowTooltip: true },
    { prop: 'username', label: '发布者', width: 120 },
    { prop: 'note', label: '所属笔记', minWidth: 150, showOverflowTooltip: true },
    { prop: 'parentId', label: '父评论ID', width: 100, formatter: (row: any) => {
      return row.parentId || '-'
    }},
    { prop: 'likes', label: '点赞数', width: 80 },
    { prop: 'replies', label: '回复数', width: 80 },
    { prop: 'createdAt', label: '创建日期', width: 120 }
  ],
  actions: [
    { label: '查看', action: 'view' },
    { label: '删除', action: 'delete', danger: true, permission: 'COMMENT_DELETE' }
  ]
}

