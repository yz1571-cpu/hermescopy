# BIC-QA API 上传 — 请求格式实录

## 工具更新 (成功)

```
POST http://106.38.159.13:8081/api/tool/update
Content-Type: multipart/form-data; boundary=----FormBoundary7MA4YWxkTrZu0gW
Authorization: Bearer sk-rzmSg...4Irm

------FormBoundary7MA4YWxkTrZu0gW
Content-Disposition: form-data; name="toolId"

78
------FormBoundary7MA4YWxkTrZu0gW
Content-Disposition: form-data; name="toolName"

KES 诊断分析工具
------FormBoundary7MA4YWxkTrZu0gW
Content-Disposition: form-data; name="toolCode"

kes_diagnostic_zyy_2026
------FormBoundary7MA4YWxkTrZu0gW
Content-Disposition: form-data; name="code"

2104
------FormBoundary7MA4YWxkTrZu0gW
Content-Disposition: form-data; name="accessScope"

private
------FormBoundary7MA4YWxkTrZu0gW
Content-Disposition: form-data; name="file"; filename="kes_diagnostic_sdk.py"
Content-Type: text/x-python

<file content>
------FormBoundary7MA4YWxkTrZu0gW--
```

Response:
```json
{"status":"success","data":{"toolId":78,"toolName":"KES 诊断分析工具","toolCode":"kes_diagnostic_zyy_2026","code":"2104","dbTypeName":"PG兼容生态","auditStatus":"pending"},"message":"工具更新成功"}
```

## 材料包上传 (成功)

```
POST http://106.38.159.13:8081/api/achievementResult/add
Content-Type: multipart/form-data; boundary=----FormBoundary7MA4YWxkTrZu0gW
Authorization: Bearer sk-rzmSg...4Irm

------FormBoundary7MA4YWxkTrZu0gW
Content-Disposition: form-data; name="file"; filename="kes_diagnostic_submit.zip"
Content-Type: application/zip

<zip content>
------FormBoundary7MA4YWxkTrZu0gW--
```

Response:
```json
{"status":"success","data":{"achievementId":9,"fileName":"kes_diagnostic_submit.zip","fileSize":317440,"fileMd5":"88d12c17928467aec557bc94f31a595f"},"message":"成果文件保存成功"}
```

## 工具列表查询

```
POST http://106.38.159.13:8081/api/tool/list
Content-Type: application/json
Authorization: Bearer sk-rzmSg...4Irm

{"keyword":"","supportOs":"","supportArch":"","code":"","accessScope":"","auditStatus":"","pageNum":1,"pageSize":10}
```

## 注意事项

- `code` 字段在 list 返回中可能是 `None`，但 add/update 时必须传 `"2104"`
- 工具名称全局唯一，重复会报 "已存在，不能重复"
- 所有 multipart 请求必须用正确的 boundary 分隔符
- API 超时建议设 60s+
- API Key 从 `bic-qa.conf` 的 `[default]` section 的 `api_key` 字段读取
