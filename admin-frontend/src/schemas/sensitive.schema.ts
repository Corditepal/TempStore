export const sensitiveSchema = {
  columns: [
    { prop: 'id', label: 'ID', width: 80 },
    { prop: 'noteId', label: '笔记ID', width: 100 },
    { prop: 'status', label: '状态', width: 100, formatter: (row: any) => {
      const statusMap: Record<string, string> = {
        'FLAGGED': '待审核',
        'PASSED': '已通过',
        'BANNED': '已删除'
      }
      return statusMap[row.status] || row.status
    }},
    { prop: 'isHandled', label: '已处理', width: 100, formatter: (row: any) => {
      return row.isHandled ? '是' : '否'
    }},
    { prop: 'adminComment', label: '管理员备注', minWidth: 200, showOverflowTooltip: true },
    { prop: 'createdAt', label: '创建时间', width: 180, formatter: (row: any) => {
      return new Date(row.createdAt).toLocaleString('zh-CN')
    }}
  ],
  actions: [
    { label: '查看', action: 'view' },
    { label: '审核', action: 'review', permission: 'SENSITIVE_REVIEW' }
  ]
}

