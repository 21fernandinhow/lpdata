---
title: MCP server
description: Connect Claude Code or another MCP client to the LPData MCP server at https://api.lpdata.io/mcp to create and edit landing pages by talking to an agent.
---

# Manage content through an agent

LPData exposes its management operations as an [MCP](https://modelcontextprotocol.io) server hosted alongside the API, at `https://api.lpdata.io/mcp`. An agent connected to it creates landing pages, writes the Content Document, uploads files and checks the public read without you assembling HTTP calls by hand.

There is nothing to install: you add a URL and an API token to your MCP client.

This page is for the **developer** building the landing page. The tools are the same operations described in [Landing Pages](/en/landing-pages) and [Assets](/en/assets), one tool per operation.

## Create an API token

The server identifies you by an [API token](/en/authentication#api-tokens), sent in the `Authorization: Bearer <token>` header. The token gives the same access as your account, does not expire, and can be revoked at any time without changing your password.

The simplest way is the [Dashboard](/en/dashboard#api-tokens): on the **Tokens** tab, click **Novo token** (New token). Give it a name that says where it will live, such as `Claude Code on the laptop`, and copy the token: it appears only once.

Through the API, create the token with the access token from sign-in, as shown in [Create an API token](/en/authentication#create-an-api-token), and copy the `token` from the response.

## Add the server to your MCP client

Store the token **literally**, in a configuration file kept outside your repository. In Claude Code:

```sh
claude mcp add --transport http lpdata https://api.lpdata.io/mcp \
  -H "Authorization: Bearer lpd_<your-token>"

claude mcp get lpdata   # should answer ✔ Connected
```

That writes to local scope, in `~/.claude.json`. In any other client, the equivalent is the same URL with the same header:

```json
{
  "mcpServers": {
    "lpdata": {
      "type": "http",
      "url": "https://api.lpdata.io/mcp",
      "headers": {
        "Authorization": "Bearer lpd_<your-token>"
      }
    }
  }
}
```

<Warning>
That file now holds your API token. Keep it outside your repository and **do not commit it**. If it leaks, [revoke the token](/en/authentication#revoke-an-api-token): it stops working immediately.
</Warning>

### Why not `${LPDATA_TOKEN}` in the configuration

Referencing environment variables from the configuration looks safer, and it does work — as long as the MCP client inherits your shell environment. A client launched from its application icon or from an editor extension **does not read your `~/.zshrc`**: the variable arrives empty and the connection fails.

The symptom is treacherous because it depends on how you opened the program: it works when you start from a terminal and fails when you start from the icon, which reads as intermittence with no cause. That is why the literal token, kept outside the repository, is the recommended route.

The token says **who** is calling: each person creates their own and sees only their own Landing Pages and Assets. There is no login, logout or refresh tool, and the server never hands the token to the agent.

Ask the agent to call `check_connection`. It answers with the account `id` and email, which confirms the token reached the server.

## Prepare the shell before uploading files

Uploading Assets does not go through MCP: `get_asset_upload_command` returns a command the **agent runs in its own shell**, and that command reads the token from the environment. Registering the server with a literal token fixes the connection, but does not put the token in the shell.

Set the variable in the shell where the agent runs commands. It can be the same token as in the configuration:

```sh
export LPDATA_TOKEN="lpd_<your-token>"
export LPDATA_URL="https://api.lpdata.io"
```

`LPDATA_URL` is optional and falls back to `https://api.lpdata.io` when unset. Confirm the token arrived by asking the agent to run:

```sh
printenv LPDATA_TOKEN
```

<Warning>
With `LPDATA_TOKEN` empty, the upload goes out without a token and gets a `401` saying `You need to sign in or sign up before continuing`. That message means an empty variable, not a revoked token. A wrong or revoked token gets a `401` saying `Invalid or revoked API token`.
</Warning>

## Tools

| Tool | What it does |
| --- | --- |
| `check_connection` | Returns the authenticated account. Carries the Content Document contract in its description |
| `create_landing_page` | Creates a Landing Page with `name`, `current_data` and `allowed_hosts` |
| `list_landing_pages` | Lists the account Landing Pages, without `current_data` |
| `get_landing_page` | Returns one of your Landing Pages, `current_data` included |
| `update_landing_page` | Updates `name`, `current_data` or `allowed_hosts`; whatever you omit is left alone |
| `delete_landing_page` | Removes a Landing Page |
| `get_public_content` | Reads the Content Document by `public_id`, raw, as the Consuming Application receives it. It does not have the public endpoint's [rate limit](/en/public-content#rate-limits), because the API token already identifies the caller |
| `list_assets` | Lists the account Assets with their `public_url` |
| `get_asset_upload_command` | Builds the shell command that uploads a file |
| `delete_asset` | Removes an Asset |

Use `id` with the management tools and `public_id` with `get_public_content`; the two identifiers are not interchangeable.

## The Content Document contract

The agent receives this contract in the `check_connection` description, so it does not need this page to write a valid document. It is here for you to check what the agent produced.

- `current_data` is a non-null JSON value; objects and arrays nest freely and may be empty.
- A primitive value may never sit loose inside an object or an array. Every leaf is an Editable Field.
- An Editable Field is an object carrying **both** `value` and `type`. Carrying only one of them is invalid.
- `string`, `text`, `url`, `hosted_file` and `external_file` take a string; `number` takes a number; `boolean` takes `true` or `false`.
- `hosted_file` and `external_file` hold the URL itself in `value`.
- Keys beyond `value` and `type` are accepted; this is how `dashboard_config` travels.

```json
{
  "hero": {
    "title": { "value": "Welcome", "type": "string" },
    "cta_url": { "value": "https://example.com", "type": "url" }
  },
  "features": [
    { "name": { "value": "Fast", "type": "string" } }
  ]
}
```

Sending `{ "features": ["Fast"] }` is refused, because `"Fast"` is a bare string inside an array:

```text
Current data contains a value outside an editable field at $.features[0]
```

The MCP server neither validates nor fixes the document: the API is what refuses it, and the agent receives the whole message, field path included.

## Upload a file

The server is remote and cannot read your disk, so it does not transfer bytes. `get_asset_upload_command` returns the command for the agent to run in its own shell:

```sh
FILE='/path/to/hero.webp'

curl -s -X POST "${LPDATA_URL:-https://api.lpdata.io}/assets" \
  -H "Authorization: Bearer $LPDATA_TOKEN" -F "asset[file]=@$FILE"
```

The shell is what expands `$LPDATA_TOKEN`: the agent writes the command but never sees the token. Run the command as it is. If it answers `401`, go back to [preparing the shell](#prepare-the-shell-before-uploading-files).

The response carries the Asset `public_url`. Use that URL as the `value` of a `hosted_file` Editable Field.

## A complete flow

1. `check_connection` confirms the account.
2. `create_landing_page` creates the page with its initial Content Document and returns the `id` and the `public_id`.
3. `get_asset_upload_command` builds the command; the agent runs it and gets the image `public_url`.
4. `update_landing_page` writes the document with that `public_url` in a `hosted_file` field.
5. `get_public_content` reads by `public_id` and shows exactly what the Consuming Application will receive.

Remember that `current_data` is always replaced whole: to change one field, the agent sends the complete document with that field changed. LPData keeps no history of the document.

## Errors

The server passes the API errors through without reformulating them.

| Situation | What the agent receives |
| --- | --- |
| Missing, invalid or revoked API token | `401 Unauthorized` telling it to send a valid API token in `Authorization: Bearer <token>` |
| Account left without e-mail confirmation for more than 7 days | `401 Unauthorized` saying to confirm the account's e-mail |
| Document outside the contract | The list of validation messages, each with the field path |
| Unknown `id` or `public_id`, or a resource owned by another account | `Landing page not found` or `Asset not found` |
