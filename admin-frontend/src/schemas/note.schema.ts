export const noteSchema = {
  columns: [
    { prop: 'id', label: 'ID', width: 80 },
    { prop: 'preview', label: '标题', minWidth: 200 }, // 后端返回的是 preview 字段
    { prop: 'author', label: '作者', width: 120 },
    { prop: 'tag', label: '标签', width: 120 },
    { prop: 'createdAt', label: '创建时间', width: 180, formatter: (row: any) => {
      return row.createdAt ? new Date(row.createdAt).toLocaleString('zh-CN') : '-'
    }}
  ],
  actions: [
    { label: '查看', action: 'view' },
    { label: '删除', action: 'delete', danger: true, permission: 'NOTE_DELETE' }
  ]
}

