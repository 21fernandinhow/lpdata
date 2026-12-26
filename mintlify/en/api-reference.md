---
title: API reference
description: Every endpoint of the LPData REST API, with method, required access, success response, and error codes.
---

# API reference

This manual reference describes the endpoints used by consumer-application owners. LPData does not publish an OpenAPI specification in this version.

The API base URL is `https://api.lpdata.io`; the endpoints below are relative to it. Detailed examples are available in the [Authentication](/en/authentication), [Landing Pages](/en/landing-pages), and [Assets](/en/assets) guides.

## Authentication

Endpoints marked as authenticated require `Authorization: Bearer <token>`, with the access token from sign-in or an [API token](/en/authentication#api-tokens). The API token routes accept only the access token. Sign-in, sign-up, e-mail confirmation and password reset do not require a token. `PUT /auth` accepts only the access token. `POST /auth/refresh` accepts the refresh token in the body. `DELETE /auth/sign_out` requires the refresh token in the body; the access token in the header is optional but recommended.

| Method | Endpoint | Access | Success |
| --- | --- | --- | --- |
| `POST` | `/auth/sign_up` | Public | `201 Created`; user and tokens |
| `POST` | `/auth/sign_in` | Public | `200 OK`; user and tokens |
| `POST` | `/auth/refresh` | Refresh token in JSON | `200 OK`; user and new token pair |
| `GET` | `/auth/me` | Bearer | `200 OK`; authenticated user |
| `DELETE` | `/auth/sign_out` | Refresh token in JSON; optional Bearer | `204 No Content` |
| `GET` | `/auth/confirmation` | Confirmation token in the query | `200 OK`; confirmed user |
| `POST` | `/auth/confirmation` | Public | `201 Created`; sends the confirmation link again |
| `POST` | `/auth/password` | Public | `201 Created`; sends the password reset link |
| `PUT` | `/auth/password` | Reset token in JSON | `204 No Content`; password reset |
| `PUT` | `/auth` | Bearer with access token and current password in JSON | `204 No Content`; e-mail or password changed |
| `POST` | `/auth/api_tokens` | Bearer with access token | `201 Created`; API token, with the `token` shown only in this response |
| `GET` | `/auth/api_tokens` | Bearer with access token | `200 OK`; the account's API tokens, without the `token` |
| `DELETE` | `/auth/api_tokens/:id` | Bearer with access token | `204 No Content` |

## Landing Pages

| Method | Endpoint | Access | Success |
| --- | --- | --- | --- |
| `POST` | `/manage/landing_pages` | Bearer | `201 Created`; created Landing Page |
| `GET` | `/manage/landing_pages` | Bearer | `200 OK`; owned Landing Pages |
| `GET` | `/manage/landing_pages/:id` | Bearer | `200 OK`; owned Landing Page |
| `PATCH` | `/manage/landing_pages/:id` | Bearer | `200 OK`; updated Landing Page |
| `DELETE` | `/manage/landing_pages/:id` | Bearer | `204 No Content` |
| `GET` | `/landing_pages/:public_id` | Public | `200 OK`; Content Document JSON |

`current_data` contains the Content Document defined by the application. When you send this field in a `PATCH`, the entire document is replaced. Use `id` in authenticated routes and `public_id` for public reads. Public reads return the JSON directly, without a wrapper.

## Assets

All Asset routes require a Bearer token. Uploads use multipart form data in the `asset[file]` field.

| Method | Endpoint | Access | Success |
| --- | --- | --- | --- |
| `GET` | `/assets` | Bearer | `200 OK`; owned Assets |
| `POST` | `/assets` | Bearer | `201 Created`; uploaded Asset |
| `GET` | `/assets/:id` | Bearer | `200 OK`; owned Asset |
| `DELETE` | `/assets/:id` | Bearer | `204 No Content` |

## MCP server

| Method | Endpoint | Access | Success |
| --- | --- | --- | --- |
| `POST` | `/mcp` | Bearer with API token | `200 OK`; Model Context Protocol JSON-RPC response |

The endpoint speaks the MCP Streamable HTTP transport and is meant for an MCP client, not for direct calls. Its tools cover the same operations as this reference; see [MCP server](/en/mcp-server). A missing, invalid or revoked API token returns `401 Unauthorized`. The access token from sign-in does not authenticate the MCP server.

## Error responses

| Code | When it occurs |
| --- | --- |
| `401 Unauthorized` | Missing, invalid or revoked token, incorrect sign-in credentials, or an account left unconfirmed for more than 7 days |
| `403 Forbidden` | API token sent to an API token route, which requires the access token |
| `404 Not Found` | Unknown identifier or resource not owned by the authenticated user |
| `422 Unprocessable Content` | Invalid sign-up, Landing Page, or Asset data; the body contains `errors` with the messages. On the confirmation, password and account change routes, errors come by field (see [Authentication](/en/authentication#confirm-the-e-mail)) |
| `429 Too Many Requests` | Rate limit exceeded on public reads (see [Rate limits](/en/public-content#rate-limits)) or on sign-up, sign-in, refresh, resending the confirmation and asking for a password reset (see [Rate limits](/en/authentication#rate-limits)); check the `Retry-After` header |