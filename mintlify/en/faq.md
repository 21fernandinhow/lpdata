---
title: FAQ
description: "Short answers about LPData, the headless CMS for landing pages: token-free reads, updates without redeploying, rate limits, Next.js, the Dashboard, and agents."
---

# Frequently asked questions about LPData

## What is LPData?

LPData is a headless CMS for landing pages, focused on simplicity and flexibility. It stores a landing page's text, links, numbers, and files and serves them as JSON through an API. Your frontend fetches that JSON and builds the page.

## How is LPData different from a traditional headless CMS?

LPData does not ask you to model content types before you start. Each Landing Page has a single Content Document, with the JSON structure your frontend already expects. The only rule is that every value sits in an Editable Field with `value` and `type`. See [Content Document](/en/landing-pages#content-document).

## How do I change the landing page text without redeploying?

Update the Content Document in LPData, in the [Dashboard](/en/dashboard) or with `PATCH /manage/landing_pages/:id`. Your frontend reads the content from the API, so the next read already returns the new text, without changing code or redeploying the site.

## Does LPData host or render my page?

No. LPData stores and serves the content; your frontend handles layout, styles, and hosting. LPData only hosts the [Assets](/en/assets), such as images, that you use in the content.

## Do I need a token to read published content?

No. The public read at `GET https://api.lpdata.io/landing_pages/<public_id>` requires no account or token. A token is only needed to create and change content. See [Read published content](/en/public-content).

## What is the difference between `id` and `public_id`?

The `id` identifies the Landing Page in authenticated management routes, such as `PATCH /manage/landing_pages/:id`. The `public_id` is the stable identifier your application uses for the public read. They are not interchangeable: the `id` does not work in the public read.

## Does it work with Next.js, React, Vue, or another framework?

Yes. The public read is a `GET` that returns JSON, so it works with any framework or language that can make an HTTP request. For Next.js, see [Use with Next.js](/en/nextjs).

## How do I update a single field of the content?

Send the whole Content Document with the field changed. When a `PATCH` includes `current_data`, it replaces the entire document; LPData does not merge fields. Read the current document with `GET /manage/landing_pages/:id`, change the field, and send the result.

## Can people who do not code edit the content?

Yes. In the [Dashboard](https://dashboard.lpdata.io), they edit text, numbers, links, and images in a form, without seeing code. See [Dashboard](/en/dashboard).

## Where do I store the landing page images?

Upload the image to LPData as an [Asset](/en/assets) and use the returned `public_url` in an Editable Field of type `hosted_file`. If the file already lives on another site, use its URL in a field of type `external_file`.

## How many reads per minute does the API accept?

Per IP and per minute, the public read accepts 1,000 browser reads from an [allowed host](/en/landing-pages#allowed-hosts) and 30 reads in every other case, such as server-side calls. Above that, the API returns `429 Too Many Requests`. See [Rate limits](/en/public-content#rate-limits).

## Why does my server get `429 Too Many Requests`?

Server-side calls are limited to 30 reads per minute per IP. Cache the response instead of reading LPData on every visit; in Next.js, use `fetch` with `next: { revalidate: 60 }`. See [Use with Next.js](/en/nextjs#why-use-revalidate).

## Can I manage content with an AI agent?

Yes. LPData has an [MCP server](/en/mcp-server) at `https://api.lpdata.io/mcp`. Connect Claude Code or another MCP client with an API token and ask the agent to create landing pages, write the content, and upload files.

## Does LPData have an OpenAPI specification?

Not in this version. The [API reference](/en/api-reference) lists every endpoint, the access each one requires, and the responses.
