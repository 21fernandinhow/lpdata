# Drives the MCP endpoint over HTTP the way a client does: one handshake per
# session, then JSON-RPC calls carrying the session id the server issued.
module McpTestHelper
  PROTOCOL_VERSION = "2025-06-18"

  def mcp_connect(token:)
    @mcp_token = token
    @mcp_session_id = nil

    result = mcp_request("initialize", {
      protocolVersion: PROTOCOL_VERSION,
      capabilities: {},
      clientInfo: { name: "lpdata-test-client", version: "1.0" }
    })

    @mcp_session_id = response.headers["mcp-session-id"]
    mcp_notify("notifications/initialized")
    result
  end

  # headers: extra headers for this one request, e.g. to send a credential
  # other than the session's API token.
  def mcp_request(method, params = nil, token: @mcp_token, headers: {})
    @mcp_request_id = (@mcp_request_id || 0) + 1
    body = { jsonrpc: "2.0", id: @mcp_request_id, method: method }
    body[:params] = params if params

    post "/mcp", params: body.to_json, headers: mcp_headers(token: token).merge(headers)

    response.body.present? ? JSON.parse(response.body) : nil
  end

  def mcp_notify(method, params = nil)
    body = { jsonrpc: "2.0", method: method }
    body[:params] = params if params

    post "/mcp", params: body.to_json, headers: mcp_headers
  end

  def mcp_tools
    mcp_request("tools/list").dig("result", "tools")
  end

  # Returns the tool result envelope: { "content" => [...], "isError" => bool }.
  def mcp_call_tool(name, arguments = {})
    mcp_request("tools/call", { name: name, arguments: arguments }).fetch("result")
  end

  def mcp_tool_text(name, arguments = {})
    mcp_call_tool(name, arguments).dig("content", 0, "text")
  end

  def mcp_tool_json(name, arguments = {})
    JSON.parse(mcp_tool_text(name, arguments))
  end

  private

  def mcp_headers(token: @mcp_token)
    headers = {
      "Content-Type" => "application/json",
      "Accept" => "application/json, text/event-stream"
    }
    headers["Authorization"] = "Bearer #{token}" if token
    headers["Mcp-Session-Id"] = @mcp_session_id if @mcp_session_id

    headers
  end
end
