---
title: Referência da API
description: Todos os endpoints da API REST do LPData, com método, acesso exigido, resposta de sucesso e códigos de erro.
---

# Referência da API

Esta referência manual descreve os endpoints usados pelos donos das Aplicações Consumidoras. O LPData não publica uma especificação OpenAPI nesta versão.

A URL base da API é `https://api.lpdata.io`; os endpoints abaixo são relativos a ela. Os exemplos detalhados estão nos guias de [Autenticação](/authentication), [Landing Pages](/landing-pages) e [Assets](/assets).

## Autenticação

Endpoints marcados como autenticados exigem `Authorization: Bearer <token>`, com o token de acesso do login ou um [token de API](/authentication#tokens-de-api). As rotas de tokens de API aceitam só o token de acesso. Login, cadastro, confirmação de e-mail e redefinição de senha não exigem token. `PUT /auth` aceita só o token de acesso. `POST /auth/refresh` recebe o refresh token no corpo. `DELETE /auth/sign_out` exige o refresh token no corpo; o access token no header é opcional, mas recomendado.

| Método | Endpoint | Acesso | Sucesso |
| --- | --- | --- | --- |
| `POST` | `/auth/sign_up` | Público | `201 Created`; usuário e tokens |
| `POST` | `/auth/sign_in` | Público | `200 OK`; usuário e tokens |
| `POST` | `/auth/refresh` | Refresh token no JSON | `200 OK`; usuário e novo par de tokens |
| `GET` | `/auth/me` | Bearer | `200 OK`; usuário autenticado |
| `DELETE` | `/auth/sign_out` | Refresh token no JSON; Bearer opcional | `204 No Content` |
| `GET` | `/auth/confirmation` | Token de confirmação na query | `200 OK`; usuário confirmado |
| `POST` | `/auth/confirmation` | Público | `201 Created`; reenvia o link de confirmação |
| `POST` | `/auth/password` | Público | `201 Created`; envia o link de redefinição de senha |
| `PUT` | `/auth/password` | Token de redefinição no JSON | `204 No Content`; senha redefinida |
| `PUT` | `/auth` | Bearer com token de acesso e senha atual no JSON | `204 No Content`; e-mail ou senha trocados |
| `POST` | `/auth/api_tokens` | Bearer com token de acesso | `201 Created`; token de API, com o `token` visível só nesta resposta |
| `GET` | `/auth/api_tokens` | Bearer com token de acesso | `200 OK`; tokens de API da conta, sem o `token` |
| `DELETE` | `/auth/api_tokens/:id` | Bearer com token de acesso | `204 No Content` |

## Landing Pages

| Método | Endpoint | Acesso | Sucesso |
| --- | --- | --- | --- |
| `POST` | `/manage/landing_pages` | Bearer | `201 Created`; Landing Page criada |
| `GET` | `/manage/landing_pages` | Bearer | `200 OK`; Landing Pages próprias |
| `GET` | `/manage/landing_pages/:id` | Bearer | `200 OK`; Landing Page própria |
| `PATCH` | `/manage/landing_pages/:id` | Bearer | `200 OK`; Landing Page atualizada |
| `DELETE` | `/manage/landing_pages/:id` | Bearer | `204 No Content` |
| `GET` | `/landing_pages/:public_id` | Público | `200 OK`; Documento de Conteúdo em JSON |

O campo `current_data` contém o Documento de Conteúdo definido pela aplicação. Ao enviar esse campo num `PATCH`, o documento inteiro é substituído. Use o `id` nas rotas autenticadas e o `public_id` na leitura pública. A leitura pública retorna o JSON diretamente, sem envelope.

## Assets

Todas as rotas de Assets exigem Bearer token. Upload usa multipart form data no campo `asset[file]`.

| Método | Endpoint | Acesso | Sucesso |
| --- | --- | --- | --- |
| `GET` | `/assets` | Bearer | `200 OK`; Assets próprios |
| `POST` | `/assets` | Bearer | `201 Created`; Asset enviado |
| `GET` | `/assets/:id` | Bearer | `200 OK`; Asset próprio |
| `DELETE` | `/assets/:id` | Bearer | `204 No Content` |

## Servidor MCP

| Método | Endpoint | Acesso | Sucesso |
| --- | --- | --- | --- |
| `POST` | `/mcp` | Bearer com token de API | `200 OK`; resposta JSON-RPC do Model Context Protocol |

O endpoint fala o transporte Streamable HTTP do MCP e é feito para um cliente MCP, não para chamadas diretas. As ferramentas cobrem as mesmas operações desta referência; veja [Servidor MCP](/mcp-server). Token de API ausente, inválido ou revogado retorna `401 Unauthorized`. O token de acesso do login não autentica o servidor MCP.

## Respostas de erro

| Código | Quando ocorre |
| --- | --- |
| `401 Unauthorized` | Token ausente, inválido ou revogado, credenciais de login incorretas, ou conta sem confirmação há mais de 7 dias |
| `403 Forbidden` | Token de API enviado a uma rota de tokens de API, que exige o token de acesso |
| `404 Not Found` | Identificador inexistente ou recurso que não pertence ao usuário autenticado |
| `422 Unprocessable Content` | Dados de cadastro, Landing Page ou Asset inválidos; o corpo traz `errors` com as mensagens. Nas rotas de confirmação, senha e troca de e-mail, os erros vêm por campo (veja [Autenticação](/authentication#confirmar-o-e-mail)) |
| `429 Too Many Requests` | Limite excedido na leitura pública (veja [Limite de leituras](/public-content#limite-de-leituras)) ou no cadastro, login, refresh, reenvio de confirmação e pedido de redefinição de senha (veja [Limite de tentativas](/authentication#limite-de-tentativas)); consulte o header `Retry-After` |