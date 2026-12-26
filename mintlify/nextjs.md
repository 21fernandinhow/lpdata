---
title: Usar com Next.js
description: Busque o conteúdo do LPData num Server Component do Next.js com fetch e revalidate, sem token, e mostre as alterações sem novo deploy.
---

# Use o LPData com Next.js

Num app Next.js com App Router, busque o Documento de Conteúdo num Server Component com `fetch` e `next: { revalidate }`. O conteúdo chega no HTML da página, e uma alteração no LPData aparece no site sem novo deploy.

A leitura é pública: não precisa de token nem de conta. Você só precisa do Identificador Público (`public_id`) da Landing Page, retornado ao [criar a Landing Page](/landing-pages#criar).

## Configure o Identificador Público

Guarde o `public_id` numa variável de ambiente, por exemplo em `.env.local`:

```bash
LPDATA_PUBLIC_ID=3407
```

O `public_id` não é segredo: qualquer pessoa pode ler o conteúdo publicado com ele.

## Busque o conteúdo num Server Component

Descreva o seu Documento de Conteúdo com tipos e busque-o na página:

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
  if (!res.ok) throw new Error(`LPData respondeu ${res.status}`);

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

O tipo `Content` segue a estrutura do seu documento. O LPData não impõe essa estrutura; ele só exige que cada valor esteja num Campo Editável com `value` e `type`. Veja [Documento de Conteúdo](/landing-pages#documento-de-conteúdo).

## Por que usar `revalidate`

Com `revalidate: 60`, o Next.js guarda a resposta em cache e busca de novo no LPData no máximo a cada 60 segundos. Uma alteração no conteúdo aparece no site em até 60 segundos.

O cache também protege o limite de leituras. Chamadas feitas pelo servidor não têm o header `Origin` de um host permitido, por isso cada IP pode fazer 30 leituras por minuto. Veja [Limite de leituras](/public-content#limite-de-leituras). Não use `cache: "no-store"`: cada visita viraria uma leitura e o servidor receberia `429 Too Many Requests`.

Quando a leitura falha durante a revalidação, o `throw` faz o Next.js continuar servindo a última versão gerada e tentar de novo na próxima requisição. Assim um `429` ou uma falha de rede não derruba a página. Um `public_id` inexistente retorna `404`, que o exemplo converte na página 404 com `notFound()`.

<Note>
Este exemplo usa o cache do `fetch` sem `cacheComponents`. Se o seu app ativou `cacheComponents`, use o modelo de cache correspondente da documentação do Next.js.
</Note>

## Ler no navegador

Para buscar o conteúdo depois que a página carrega, use um Client Component. A leitura pública aceita chamadas de qualquer origem:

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

Cadastre os hosts do seu site em [`allowed_hosts`](/landing-pages#hosts-permitidos): leituras do navegador vindas deles têm limite de 1.000 por minuto. Prefira o Server Component quando o conteúdo precisa estar no HTML inicial, como para mecanismos de busca.
