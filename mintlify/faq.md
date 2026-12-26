---
title: Perguntas frequentes
description: "Respostas curtas sobre o LPData, o headless CMS para landing pages: leitura sem token, atualização sem deploy, limites, Next.js, Dashboard e agentes."
---

# Perguntas frequentes sobre o LPData

## O que é o LPData?

O LPData é um headless CMS para landing pages, com foco em simplicidade e flexibilidade. Ele guarda os textos, links, números e arquivos de uma landing page e os serve em JSON por uma API. O seu frontend busca esse JSON e monta a página.

## Em que o LPData é diferente de um headless CMS tradicional?

O LPData não pede que você modele tipos de conteúdo antes de começar. Cada Landing Page tem um único Documento de Conteúdo, com a estrutura JSON que o seu frontend já espera. A única regra é que cada valor fique num Campo Editável com `value` e `type`. Veja [Documento de Conteúdo](/landing-pages#documento-de-conteúdo).

## Como mudo o texto da landing page sem fazer deploy?

Atualize o Documento de Conteúdo no LPData, pelo [Dashboard](/dashboard) ou com `PATCH /manage/landing_pages/:id`. O seu frontend lê o conteúdo pela API, por isso a próxima leitura já traz o texto novo, sem alterar o código nem publicar o site de novo.

## O LPData hospeda ou renderiza a minha página?

Não. O LPData guarda e serve o conteúdo; o seu frontend cuida do layout, dos estilos e da hospedagem. O LPData hospeda só os [Assets](/assets), como imagens, que você usa no conteúdo.

## Preciso de token para ler o conteúdo publicado?

Não. A leitura pública em `GET https://api.lpdata.io/landing_pages/<public_id>` não exige conta nem token. Token só é necessário para criar e alterar conteúdo. Veja [Ler conteúdo publicado](/public-content).

## Qual a diferença entre `id` e `public_id`?

O `id` identifica a Landing Page nas rotas autenticadas de gerenciamento, como `PATCH /manage/landing_pages/:id`. O `public_id` é o identificador estável que a sua aplicação usa na leitura pública. Os dois não são intercambiáveis: o `id` não funciona na leitura pública.

## Funciona com Next.js, React, Vue ou outro framework?

Sim. A leitura pública é um `GET` que devolve JSON, então funciona em qualquer framework ou linguagem que faça uma requisição HTTP. Para Next.js, veja [Usar com Next.js](/nextjs).

## Como atualizo só um campo do conteúdo?

Envie o Documento de Conteúdo inteiro, com o campo alterado. Ao receber `current_data`, o `PATCH` substitui o documento todo; o LPData não mescla campos. Leia o documento atual com `GET /manage/landing_pages/:id`, altere o campo e envie o resultado.

## Quem não programa consegue editar o conteúdo?

Sim. No [Dashboard](https://dashboard.lpdata.io), a pessoa edita textos, números, links e imagens por um formulário, sem ver código. Veja [Dashboard](/dashboard).

## Onde guardo as imagens da landing page?

Envie a imagem ao LPData como [Asset](/assets) e use a `public_url` retornada num Campo Editável do tipo `hosted_file`. Se o arquivo já está em outro site, use a URL dele num campo do tipo `external_file`.

## Quantas leituras por minuto a API aceita?

A leitura pública aceita, por IP e por minuto, 1.000 leituras do navegador vindas de um [host permitido](/landing-pages#hosts-permitidos) e 30 leituras nos demais casos, como chamadas feitas por servidores. Acima disso, a API retorna `429 Too Many Requests`. Veja [Limite de leituras](/public-content#limite-de-leituras).

## Por que o meu servidor recebe `429 Too Many Requests`?

Chamadas feitas por servidores têm limite de 30 leituras por minuto por IP. Guarde a resposta em cache em vez de ler o LPData a cada visita; no Next.js, use `fetch` com `next: { revalidate: 60 }`. Veja [Usar com Next.js](/nextjs#por-que-usar-revalidate).

## Consigo gerenciar o conteúdo com um agente de IA?

Sim. O LPData tem um [servidor MCP](/mcp-server) em `https://api.lpdata.io/mcp`. Conecte o Claude Code ou outro cliente MCP com um token de API e peça ao agente para criar landing pages, escrever o conteúdo e enviar arquivos.

## O LPData tem especificação OpenAPI?

Não nesta versão. A [Referência da API](/api-reference) lista todos os endpoints, o acesso que cada um exige e as respostas.
