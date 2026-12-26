---
title: Use with Next.js
description: Fetch LPData content in a Next.js Server Component with fetch and revalidate, no token required, and show changes without redeploying.
---

# Use LPData with Next.js

In a Next.js App Router app, fetch the Content Document in a Server Component with `fetch` and `next: { revalidate }`. The content is part of the page's HTML, and a change in LPData shows up on the site without a redeploy.

Reads are public: no token or account is required. You only need the Landing Page's Public ID (`public_id`), returned when you [create the Landing Page](/en/landing-pages#create).

## Configure the Public ID

Store the `public_id` in an environment variable, for example in `.env.local`:

```bash
LPDATA_PUBLIC_ID=3407
```

The `public_id` is not a secret: anyone can read the published content with it.

## Fetch the content in a Server Component

Describe your Content Document with types and fetch it in the page:

```tsx app/page.tsx
import { notFound } from "next/navigation";

type EditableField<T = string> = { value: T; type: string };

type Content = {
  hero: {
    title: EditableField;
    image: EditableField;
  };
};

async function getContent(): Promise<Content> {
  const res = await fetch(
    `https://api.lpdata.io/landing_pages/${process.env.LPDATA_PUBLIC_ID}`,
    { next: { revalidate: 60 } }
  );

  if (res.status === 404) notFound();
  if (!res.ok) throw new Error(`LPData responded ${res.status}`);

  return res.json();
}

export default async function Page() {
  const { hero } = await getContent();

  return (
    <main>
      <h1>{hero.title.value}</h1>
      <img src={hero.image.value} alt="" />
    </main>
  );
}
```

The `Content` type follows your document's structure. LPData does not impose that structure; it only requires every value to sit in an Editable Field with `value` and `type`. See [Content Document](/en/landing-pages#content-document).

## Why use `revalidate`

With `revalidate: 60`, Next.js caches the response and fetches from LPData again at most every 60 seconds. A content change shows up on the site within 60 seconds.

The cache also protects the rate limit. Server-side calls carry no `Origin` header from an allowed host, so each IP gets 30 reads per minute. See [Rate limits](/en/public-content#rate-limits). Do not use `cache: "no-store"`: every visit would become a read, and the server would get `429 Too Many Requests`.

When a read fails during revalidation, the `throw` makes Next.js keep serving the last generated version and retry on the next request. A `429` or a network failure does not take the page down. An unknown `public_id` returns `404`, which the example turns into the 404 page with `notFound()`.

<Note>
This example uses `fetch` caching without `cacheComponents`. If your app enables `cacheComponents`, use the matching caching model from the Next.js documentation.
</Note>

## Read in the browser

To fetch the content after the page loads, use a Client Component. Public reads accept calls from any origin:

```tsx app/hero.tsx
"use client";

import { useEffect, useState } from "react";

export function Hero({ publicId }: { publicId: string }) {
  const [title, setTitle] = useState<string>();

  useEffect(() => {
    fetch(`https://api.lpdata.io/landing_pages/${publicId}`)
      .then((res) => res.json())
      .then((content) => setTitle(content.hero.title.value));
  }, [publicId]);

  return <h1>{title}</h1>;
}
```

Register your site's hosts in [`allowed_hosts`](/en/landing-pages#allowed-hosts): browser reads from them get 1,000 reads per minute. Prefer the Server Component when the content must be in the initial HTML, such as for search engines.
