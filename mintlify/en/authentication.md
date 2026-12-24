---
title: Authentication
description: "Authenticate the LPData API with a Bearer token: sign-up, sign-in, refresh, e-mail confirmation, password reset, and revocable API tokens."
---

# Authenticate management operations

Creating and managing Landing Pages and Assets requires an account. Signing in returns an access token and a refresh token. Send the access token in the `Authorization` header as `Bearer <token>`.

For machines, such as the [MCP server](/en/mcp-server), scripts and file uploads by an agent, use an [API token](#api-tokens): it goes in the same header, does not expire, and you can revoke it without changing your password.

Every endpoint starts from `https://api.lpdata.io`. Do not store tokens in public source code or share them.

## Where to call authenticated routes

Call the authentication, Landing Page, and Asset routes from a server: your backend, scripts, other APIs, or tools such as curl. From the browser, these routes only accept calls from the LPData dashboard; the browser blocks the same call made by JavaScript on other sites.

[Public content reads](/en/public-content) are the exception: they accept browser calls from any origin.

## Create an account

`POST /auth/sign_up` accepts account details inside `user`:

```http
POST https://api.lpdata.io/auth/sign_up
Content-Type: application/json

{
  "user": {
    "email": "owner@example.com",
    "password": "<your-password>",
    "password_confirmation": "<your-password>"
  }
}
```

A successful signup returns `201 Created` and the tokens:

```json
{
  "user": { "id": 42, "email": "owner@example.com" },
  "access_token": "<access_token>",
  "refresh_token": "<refresh_token>"
}
```

Sign-up sends an e-mail with a confirmation link. The account works normally for 7 days without confirmation; after that, sign-in, refresh and API tokens are refused until the e-mail is confirmed. See [Confirm the e-mail](#confirm-the-e-mail).

## Sign in

`POST /auth/sign_in` uses `user.email` and `user.password`:

```http
POST https://api.lpdata.io/auth/sign_in
Content-Type: application/json

{
  "user": {
    "email": "owner@example.com",
    "password": "<your-password>"
  }
}
```

Invalid credentials return `401 Unauthorized`:

```json
{ "errors": ["Invalid email or password"] }
```

An account left unconfirmed for more than 7 days also returns `401 Unauthorized`:

```json
{ "errors": ["You have to confirm your email address before continuing."] }
```

## Get the authenticated account

`GET /auth/me` returns the identity associated with the access token:

```http
GET https://api.lpdata.io/auth/me
Authorization: Bearer <access_token>
```

```json
{ "user": { "id": 42, "email": "owner@example.com" } }
```

Without a valid token, the endpoint returns `401 Unauthorized`.

## Refresh tokens

Send the refresh token in the body of `POST /auth/refresh`. The response contains the user and a new pair of tokens; the previous refresh token is invalidated and must not be reused.

```http
POST https://api.lpdata.io/auth/refresh
Content-Type: application/json

{
  "refresh_token": "<refresh_token>"
}
```

```json
{
  "user": { "id": 42, "email": "owner@example.com" },
  "access_token": "<access_token>",
  "refresh_token": "<refresh_token>"
}
```

An invalid or expired token returns `401 Unauthorized` with `Invalid or expired refresh token`. An account left unconfirmed for more than 7 days returns `401 Unauthorized` with `You have to confirm your email address before continuing.`.

## Sign out

`DELETE /auth/sign_out` revokes the refresh token in the body and ends the session. The access token in the header is optional but recommended: when sent, it is revoked immediately; without it, it stays valid until it expires, for at most 2 hours. An already expired access token does not block signing out. On success, it returns `204 No Content`. An invalid or expired refresh token returns `401 Unauthorized`.

```http
DELETE https://api.lpdata.io/auth/sign_out
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "refresh_token": "<refresh_token>"
}
```

Use the new token pair after a refresh and discard revoked tokens after signing out.

## Confirm the e-mail

The link in the confirmation e-mail opens the dashboard at `https://dashboard.lpdata.io/confirm-email?confirmation_token=<token>`, and the dashboard confirms through the API. To confirm on your own, send the token to `GET /auth/confirmation`:

```http
GET https://api.lpdata.io/auth/confirmation?confirmation_token=<token>
Accept: application/json
```

Confirmation returns `200 OK` with the user:

```json
{ "id": 42, "email": "owner@example.com", "created_at": "2026-12-23T20:00:00.000Z", "updated_at": "2026-12-23T20:05:00.000Z" }
```

An unknown token, or one for an e-mail already confirmed, returns `422 Unprocessable Content` with the errors by field, not wrapped in `errors`. For example:

```json
{ "confirmation_token": ["is invalid"] }
```

To get the link again, send the e-mail to `POST /auth/confirmation`:

```http
POST https://api.lpdata.io/auth/confirmation
Content-Type: application/json

{
  "user": { "email": "owner@example.com" }
}
```

The response is always `201 Created` with `{}`, whether the e-mail has an account or not. The e-mail goes out only to an account still waiting for confirmation.

## Reset the password

Someone who forgot the password asks for a link at `POST /auth/password`:

```http
POST https://api.lpdata.io/auth/password
Content-Type: application/json

{
  "user": { "email": "owner@example.com" }
}
```

The response is always `201 Created` with `{}`, whether the e-mail has an account or not. The link in the e-mail opens the dashboard at `https://dashboard.lpdata.io/reset-password?reset_password_token=<token>`. It is valid for 6 hours and works only once.

With the token, `PUT /auth/password` sets the new password:

```http
PUT https://api.lpdata.io/auth/password
Content-Type: application/json

{
  "user": {
    "reset_password_token": "<token>",
    "password": "<new-password>",
    "password_confirmation": "<new-password>"
  }
}
```

The reset returns `204 No Content`, does not sign in, and ends the open sessions: refresh tokens are revoked, and access tokens already issued stay valid until they expire, for at most 2 hours. API tokens keep working. The account gets an e-mail about the change. An invalid, expired or already used token returns `422 Unprocessable Content`, with the errors by field:

```json
{ "errors": { "reset_password_token": ["is invalid"] } }
```

## Change the e-mail or the password

`PUT /auth` changes the e-mail, the password or both, with the current password in `current_password`. The route accepts only the access token from sign-in; an API token gets `401 Unauthorized`.

```http
PUT https://api.lpdata.io/auth
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "user": {
    "email": "new@example.com",
    "password": "<new-password>",
    "password_confirmation": "<new-password>",
    "current_password": "<current-password>"
  }
}
```

Send only the fields that change, always with `current_password`. The change returns `204 No Content`. A wrong current password or invalid data returns `422 Unprocessable Content`, with the errors by field in `errors`.

- **New e-mail:** takes effect only once confirmed. LPData sends the confirmation link to the new e-mail and a notice to the current one. Until confirmation, the account keeps the current e-mail.
- **New password:** ends the open sessions, as the [reset](#reset-the-password) does, including the one that made the change. The account gets an e-mail about the change.

## Rate limits

The sign-up, sign-in and refresh routes, and the ones that send e-mail, limit attempts:

| Route | Counted by | Limit |
| --- | --- | --- |
| `POST /auth/sign_in` | IP | 10 per minute |
| `POST /auth/sign_in` | Email, ignoring case and surrounding spaces | 5 per minute |
| `POST /auth/sign_up` | IP | 5 per hour |
| `POST /auth/refresh` | IP | 30 per minute |
| `POST /auth/confirmation` | IP | 10 per minute |
| `POST /auth/confirmation` | Email, ignoring case and surrounding spaces | 5 per minute |
| `POST /auth/password` | IP | 10 per minute |
| `POST /auth/password` | Email, ignoring case and surrounding spaces | 5 per minute |

Every attempt counts, successful ones included. When a limit is exceeded, the API returns `429 Too Many Requests` with the `Retry-After` header, in seconds: `60` for the per-minute limits and `3600` for sign-up.

```json
{ "error": "Too many requests" }
```

Wait for the `Retry-After` time before trying again. To stay under the refresh limit, renew the access token when it expires, not on every request.

## API tokens

An API token is a long-lived credential for machines: the [MCP server](/en/mcp-server), the agent's file upload command and your scripts. It starts with `lpd_`, works on every authenticated route in place of the access token, and gives the same access as your account. It does not expire: it stops working when you revoke it.

Create, list and revoke API tokens with the **access token** from sign-in. An API token cannot manage API tokens: these three routes refuse it with `403 Forbidden`, so a leaked token cannot create others or revoke yours.

Without coding, you do the same on the **Tokens** tab of the [Dashboard](/en/dashboard#api-tokens).

### Create an API token

`POST /auth/api_tokens` takes a name that helps you recognize the token later, such as the program or machine that will use it:

```http
POST https://api.lpdata.io/auth/api_tokens
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "api_token": { "name": "Claude Code on the laptop" }
}
```

The response is `201 Created`, with the token in `token`:

```json
{
  "api_token": {
    "id": 7,
    "name": "Claude Code on the laptop",
    "created_at": "2026-12-02T23:00:00.000Z",
    "last_used_at": null,
    "token": "lpd_<token>"
  }
}
```

<Warning>
The `token` appears **only in this response**. LPData stores only a digest of it and cannot show it again. Copy the token now and keep it somewhere safe. If you lose it, revoke it and create another.
</Warning>

An empty name returns `422 Unprocessable Content`.

From a terminal, you sign in and create the token like this (the command needs [`jq`](https://jqlang.github.io/jq/)):

```sh
ACCESS_TOKEN=$(curl -s -X POST https://api.lpdata.io/auth/sign_in \
  -H 'Content-Type: application/json' \
  -d '{"user":{"email":"<your-email>","password":"<your-password>"}}' | jq -r .access_token)

curl -s -X POST https://api.lpdata.io/auth/api_tokens \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"api_token":{"name":"Claude Code on the laptop"}}'
```

### Use an API token

Send the API token in the `Authorization` header, like the access token:

```http
GET https://api.lpdata.io/auth/me
Authorization: Bearer lpd_<token>
```

An unknown or revoked API token returns `401 Unauthorized`:

```json
{ "error": "Invalid or revoked API token" }
```

The API token of an account left unconfirmed for more than 7 days also returns `401 Unauthorized`, with `You have to confirm your email address before continuing.` in `error`.

### List API tokens

`GET /auth/api_tokens` lists your account's tokens, without the `token`. `last_used_at` shows when each was last used, or `null` if it was never used:

```http
GET https://api.lpdata.io/auth/api_tokens
Authorization: Bearer <access_token>
```

```json
{
  "api_tokens": [
    {
      "id": 7,
      "name": "Claude Code on the laptop",
      "created_at": "2026-12-02T23:00:00.000Z",
      "last_used_at": "2026-12-03T14:12:09.000Z"
    }
  ]
}
```

### Revoke an API token

`DELETE /auth/api_tokens/:id` deletes the token. It stops working immediately, even in an MCP session that is already open. The response is `204 No Content`. An `id` that does not exist or belongs to another account returns `404 Not Found`.

```http
DELETE https://api.lpdata.io/auth/api_tokens/7
Authorization: Bearer <access_token>
```
