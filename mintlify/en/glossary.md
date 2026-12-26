---
title: Glossary
description: Definitions of LPData terms, such as Content Document, Editable Field, Public ID, consumer application, Asset, and API token.
---

# LPData glossary

## Access token

The access token is the short-lived credential that sign-in returns. It goes in the `Authorization: Bearer <token>` header of authenticated routes and expires; renew it with the refresh token. See [Authentication](/en/authentication).

## Allowed hosts

Allowed hosts (`allowed_hosts`) are the frontend hosts that read a Landing Page in the browser, such as `example.com`. Reads from them get 1,000 reads per minute instead of 30. See [Allowed hosts](/en/landing-pages#allowed-hosts).

## API token

An API token is a long-lived credential for machines, such as the MCP server and scripts. It starts with `lpd_`, does not expire, and stops working when you revoke it. See [API tokens](/en/authentication#api-tokens).

## Asset

An Asset is a file hosted by LPData, such as an image, for use in content. It belongs to a User and can be used in several of their Landing Pages. The upload returns a `public_url`, which goes in an Editable Field of type `hosted_file`. See [Assets](/en/assets).

## Consumer application

The consumer application is the frontend that fetches a Landing Page's Content Document and turns it into the page visitors see. It is yours and lives outside LPData; it can use any framework, such as [Next.js](/en/nextjs).

## Content Document

The Content Document is the JSON with all of a Landing Page's content, stored in the `current_data` field. The consumer application defines its structure; LPData only requires every value to sit in an Editable Field. The document is always updated whole, never field by field. See [Landing Pages](/en/landing-pages).

## Dashboard

The [Dashboard](https://dashboard.lpdata.io) is LPData's web application for editing Landing Page content without coding, with a form or in JSON. See [Dashboard](/en/dashboard).

## Editable Field

An Editable Field is an object in the Content Document with the keys `value` and `type`, such as `{ "value": "Launch day", "type": "string" }`. The `type` sets which value the field accepts and which editor the Dashboard shows. The types are `string`, `text`, `url`, `hosted_file`, `external_file`, `number`, and `boolean`.

## External reference

An external reference is the URL of a file hosted outside LPData, used in an Editable Field of type `external_file`. It replaces an Asset when the file already lives on another site, such as a video.

## Landing Page

In LPData, a Landing Page is the record that holds the content of one page of your site. It belongs to a User and has a name, an `id`, a Public ID, a Content Document, and allowed hosts. LPData does not store the page's layout or code.

## MCP server

The LPData MCP server, at `https://api.lpdata.io/mcp`, exposes management operations to AI agents through the Model Context Protocol. The agent authenticates with an API token. See [MCP server](/en/mcp-server).

## Public ID

The Public ID (`public_id`) is the stable number the consumer application uses to read the Content Document without authentication, at `GET /landing_pages/<public_id>`. It differs from the `id`, which only works in authenticated management routes.

## Refresh token

The refresh token is the credential that sign-in returns along with the access token. Send it to `POST /auth/refresh` to get a new token pair without signing in again.

## User

The User is the person with an LPData account. They own their Landing Pages and Assets, and one account cannot access another's resources.
