# BIC-QA 浏览器插件 API 速查

插件地址：`chrome-extension://gfbncjlocfhoocbpjddcgdpkoljmhafo/pages/popup.html`

## 工具集（Toolset）API

### 新增工具
```
POST /api/tool/add
Content-Type: multipart/form-data

Fields:
  toolName:    str   (required) 工具名称
  toolCode:    str   (required) 工具编码，如 kes_diagnostic_zyy_2026
  code:        str   (optional) 数据库类型编码，如 2104
  accessScope: str   (default: private) private|public
  auditStatus: str   (default: pending)
  file:        file  (required) .py 脚本文件
```

### 更新工具
```
POST /api/tool/update
Content-Type: multipart/form-data

Fields: 同上 + toolId (required)
        编辑时 file 可选
```

### 列表查询
```
POST /api/tool/list
Body (JSON): {
  keyword, supportOs, supportArch, code,
  accessScope, auditStatus,
  pageNum, pageSize
}
```

### 删除
```
POST /api/tool/delete
Body: toolId (form-urlencoded)
```

### 获取详情
```
POST /api/tool/getById
Body: toolId (form-urlencoded)
```

## 材料上传 API

### 上传
```
POST /api/achievementResult/add
Content-Type: multipart/form-data

Fields:
  file:    file  (required) zip/rar/7z/tar/gz，最大 100MB
  remark:  str   (optional) query 参数
```

### 列表
```
POST /api/achievementResult/list
Body (JSON): {}（必传，即使为空）
```

### 更新
```
POST /api/achievementResult/update
Content-Type: multipart/form-data
Fields: achievementId (required), file, remark
```

## 数据库类型编码

| 编码 | 类型 |
|------|------|
| 2104 | PG兼容生态（KingbaseES 大赛用） |
| 2114 | KingBase |
| 2101 | Oracle |
| 2102 | MySQL兼容 |
| 2103 | 达梦 |

完整列表见 `toolset.js` 中 `DATABASE_CODE_OPTIONS`。

## API 基础 URL

SDK 默认：`http://106.38.159.13:8081/ia_knowledgeGraph`
插件 API：`http://106.38.159.13:8081`

认证方式：Bearer Token（API Key 从 `bic-qa.conf` 或设置页获取）

## 常见问题

### 新增工具时名称冲突
`/api/tool/add` 返回 `"工具名称 xxx 已存在，不能重复"` → 改用 `/api/tool/update` 并传 `toolId`。
先通过 `/api/tool/list` 查出已有工具的 `toolId`，再 update。

### 工具脚本格式
插件 HTML `accept=".py"` — 只接受单文件 Python 脚本。不要传 zip。
脚本应 `from CommUtil import ...`，平台运行时自动提供 SDK 文件。

### 直接调用 API（绕过插件）
可以用 Python `urllib` 直接调 API，无需打开浏览器插件：
- 读 `bic-qa.conf` 取 api_key
- 设 `Authorization: Bearer {api_key}`
- POST multipart/form-data 即可

### 材料上传可覆盖
多次上传以最新为准。截止前（初赛 7月25日/决赛 9月6日）随时可改。
审核状态 `pending→approved` 只是平台侧格式校验，与比赛评审无关。
