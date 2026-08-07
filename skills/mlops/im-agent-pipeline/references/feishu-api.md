# Feishu/Lark Open API Quick Reference

## Auth

```bash
# Tenant access token (2h validity)
POST https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal
Body: {"app_id": "<ID>", "app_secret": "<SECRET>"}
Response: {"code": 0, "tenant_access_token": "t-xxx", "expire": 7200}
```

All subsequent calls: `Authorization: Bearer <tenant_access_token>`

## IM (Messaging)

### List chats (groups bot is in)
```
GET /open-apis/im/v1/chats?page_size=20
```
Returns `items: []` if bot not added to any group.

### Fetch messages from a chat
```
GET /open-apis/im/v1/messages?container_id_type=chat&container_id=<chat_id>&page_size=50
```
Paginate with `page_token` from response.

### Send message
```
POST /open-apis/im/v1/messages?receive_id_type=chat_id
Body: {"receive_id": "<chat_id>", "msg_type": "text", "content": "{\"text\":\"hello\"}"}
```

## Required Permissions (app console)

- `im:message:readonly` — read messages
- `im:message` — send messages
- `im:chat:readonly` — list chats
- `contact:user.base:readonly` — read user info

## Pitfalls

- Bot must be explicitly added to each group chat
- Permission changes require app republish/approval
- `page_token` is opaque; don't modify it
- Message content is JSON-encoded string inside the response JSON

## Docs

- API Explorer: https://open.feishu.cn/api-explorer
- IM API Guide: https://open.feishu.cn/document/server-docs/im-v1/message/list
