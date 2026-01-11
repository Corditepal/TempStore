export const userSchema = {
  columns: [
    { prop: 'id', label: 'ID', width: 80 },
    { prop: 'username', label: '用户名', minWidth: 120 },
    { prop: 'studentId', label: '学号', minWidth: 120 },
    { prop: 'email', label: '邮箱', minWidth: 180 },
    { prop: 'createdAt', label: '创建时间', width: 180, formatter: (row: any) => {
      return new Date(row.createdAt).toLocaleString('zh-CN')
    }}
  ],
  actions: [
    { label: '查看笔记', action: 'viewNotes', type: 'primary', permission: 'USER_VIEW_NOTES' },
    { label: '编辑', action: 'edit', permission: 'USER_EDIT' },
    { label: '删除', action: 'delete', danger: true, permission: 'USER_DELETE' }
  ]
}

