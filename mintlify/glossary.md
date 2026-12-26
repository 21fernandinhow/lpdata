---
title: Glossário
description: Definições dos termos do LPData, como Documento de Conteúdo, Campo Editável, Identificador Público, Aplicação Consumidora, Asset e token de API.
---

# Glossário do LPData

## Aplicação Consumidora

A Aplicação Consumidora é o frontend que busca o Documento de Conteúdo de uma Landing Page e o transforma na página que o visitante vê. Ela é sua e fica fora do LPData; pode usar qualquer framework, como [Next.js](/nextjs).

## Asset

Um Asset é um arquivo hospedado pelo LPData, como uma imagem, para ser usado no conteúdo. Ele pertence a um Usuário e pode ser usado em várias Landing Pages dele. O envio retorna uma `public_url`, que vai num Campo Editável do tipo `hosted_file`. Veja [Assets](/assets).

## Campo Editável

Um Campo Editável é um objeto do Documento de Conteúdo com as chaves `value` e `type`, como `{ "value": "Launch day", "type": "string" }`. O `type` diz que valor o campo aceita e qual editor o Dashboard mostra. Os tipos são `string`, `text`, `url`, `hosted_file`, `external_file`, `number` e `boolean`.

## Dashboard

O [Dashboard](https://dashboard.lpdata.io) é a aplicação web do LPData para editar o conteúdo das Landing Pages sem programar, por um formulário ou em JSON. Veja [Dashboard](/dashboard).

## Documento de Conteúdo

O Documento de Conteúdo é o JSON com todo o conteúdo de uma Landing Page, guardado no campo `current_data`. A Aplicação Consumidora define a estrutura dele; o LPData só exige que cada valor fique num Campo Editável. O documento é atualizado inteiro, nunca campo a campo. Veja [Landing Pages](/landing-pages).

## Hosts permitidos

Os hosts permitidos (`allowed_hosts`) são os hosts do frontend que leem uma Landing Page no navegador, como `example.com`. Leituras vindas deles têm limite de 1.000 por minuto, em vez de 30. Veja [Hosts permitidos](/landing-pages#hosts-permitidos).

## Identificador Público

O Identificador Público (`public_id`) é o número estável que a Aplicação Consumidora usa para ler o Documento de Conteúdo sem autenticação, em `GET /landing_pages/<public_id>`. Ele é diferente do `id`, que só serve nas rotas autenticadas de gerenciamento.

## Landing Page

No LPData, uma Landing Page é o registro que guarda o conteúdo de uma página do seu site. Ela pertence a um Usuário e tem um nome, um `id`, um Identificador Público, um Documento de Conteúdo e hosts permitidos. O LPData não guarda o layout nem o código da página.

## Referência Externa

Uma Referência Externa é a URL de um arquivo hospedado fora do LPData, usada num Campo Editável do tipo `external_file`. Ela substitui um Asset quando o arquivo já está em outro site, como um vídeo.

## Servidor MCP

O servidor MCP do LPData, em `https://api.lpdata.io/mcp`, expõe as operações de gerenciamento a agentes de IA pelo Model Context Protocol. O agente se autentica com um token de API. Veja [Servidor MCP](/mcp-server).

## Token de acesso

O token de acesso é a credencial de curta duração que o login retorna. Ele vai no header `Authorization: Bearer <token>` das rotas autenticadas e expira; renove-o com o token de atualização. Veja [Autenticação](/authentication).

## Token de API

O token de API é uma credencial de longa duração para máquinas, como o servidor MCP e scripts. Ele começa com `lpd_`, não expira e deixa de funcionar quando você o revoga. Veja [Tokens de API](/authentication#tokens-de-api).

## Token de atualização

O token de atualização (refresh token) é a credencial que o login retorna junto do token de acesso. Envie-o a `POST /auth/refresh` para receber um novo par de tokens sem fazer login de novo.

## Usuário

O Usuário é a pessoa com conta no LPData. Ele é dono das suas Landing Pages e dos seus Assets, e uma conta não acessa os recursos de outra.
