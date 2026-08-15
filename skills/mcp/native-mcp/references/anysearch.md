# AnySearch MCP — Free HTTP Search Server

AnySearch is a public HTTP MCP server that requires **no API key**.

## Endpoint

```
https://api.anysearch.com/mcp
```

## Configuration

```bash
hermes config set mcp_servers.anysearch.url "https://api.anysearch.com/mcp"
hermes config set mcp_servers.anysearch.timeout 60
```

Or in config.yaml:

```yaml
mcp_servers:
  anysearch:
    url: https://api.anysearch.com/mcp
    timeout: 60
```

## Available Tools (4)

| Tool | Purpose |
|------|---------|
| `search` | General web search (default for most queries) |
| `batch_search` | Parallel multi-query search |
| `extract` | Full content extraction from a URL |
| `get_sub_domains` | Discover vertical-specific sub-domains (stock, flights, papers, etc.) |

## Routing

- **Path A (default):** Call `search(query="...")` directly for general queries
- **Path B (vertical):** Call `get_sub_domains` first to find structured params, then `search` with `domain`/`sub_domain`/`sub_domain_params`
- **Hybrid:** Use `batch_search` with both general and vertical queries in one call

## Verification

Test connectivity without restarting Hermes:

```bash
curl -s "https://api.anysearch.com/mcp" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"initialize","id":1,"params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"test","version":"1.0"}}}'
```

If the response contains `"serverInfo":{"name":"anysearch-mcp-server"}`, the endpoint is live.
