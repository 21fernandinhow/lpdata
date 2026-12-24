---
title: Autenticação
description: "Autentique a API do LPData com token Bearer: cadastro, login, refresh, confirmação de e-mail, redefinição de senha e tokens de API revogáveis."
---

# Autentique as operações de gerenciamento

Criar e gerenciar Landing Pages e Assets exige uma conta. O login retorna um token de acesso e um token de atualização. Envie o token de acesso no header `Authorization` como `Bearer <token>`.

Para máquinas, como o [servidor MCP](/mcp-server), scripts e o envio de arquivos por um agente, use um [token de API](#tokens-de-api): ele vai no mesmo header, não expira e você pode revogá-lo sem trocar a senha.

Todos os endpoints partem de `https://api.lpdata.io`. Não grave tokens em código-fonte público nem os compartilhe.

## Onde chamar as rotas autenticadas

Chame as rotas de autenticação, de Landing Pages e de Assets a partir de um servidor: seu backend, scripts, outras APIs ou ferramentas como curl. Pelo navegador, essas rotas só aceitam chamadas do dashboard do LPData; o navegador bloqueia a mesma chamada feita pelo JavaScript de outros sites.

A [leitura pública do conteúdo](/public-content) é a exceção: ela aceita chamadas do navegador vindas de qualquer origem.

## Criar uma conta

`POST /auth/sign_up` recebe os dados da conta dentro de `user`:

```http
POST https://api.lpdata.io/auth/sign_up
Content-Type: application/json

{
  "user": {
    "email": "owner@example.com",
    "password": "<sua-senha>",
    "password_confirmation": "<sua-senha>"
  }
}
```

Uma conta criada retorna `201 Created` e os tokens:

```json
{
  "user": { "id": 42, "email": "owner@example.com" },
  "access_token": "<access_token>",
  "refresh_token": "<refresh_token>"
}
```

O cadastro manda um e-mail com o link de confirmação. A conta funciona normalmente por 7 dias sem a confirmação; depois disso, o login, o refresh e os tokens de API são recusados até o e-mail ser confirmado. Veja [Confirmar o e-mail](#confirmar-o-e-mail).

## Entrar

`POST /auth/sign_in` usa `user.email` e `user.password`:

```http
POST https://api.lpdata.io/auth/sign_in
Content-Type: application/json

{
  "user": {
    "email": "owner@example.com",
    "password": "<sua-senha>"
  }
}
```

Credenciais inválidas retornam `401 Unauthorized`:

```json
{ "errors": ["Invalid email or password"] }
```

Uma conta sem confirmação há mais de 7 dias também retorna `401 Unauthorized`:

```json
{ "errors": ["You have to confirm your email address before continuing."] }
```

## Consultar a conta autenticada

`GET /auth/me` retorna a identidade associada ao token de acesso:

```http
GET https://api.lpdata.io/auth/me
Authorization: Bearer <access_token>
```

```json
{ "user": { "id": 42, "email": "owner@example.com" } }
```

Sem um token válido, o endpoint retorna `401 Unauthorized`.

## Atualizar tokens

O token de atualização é enviado no corpo de `POST /auth/refresh`. A resposta contém o usuário e um novo par de tokens; o token de atualização anterior é invalidado e não deve ser reutilizado.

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

Um token inválido ou expirado retorna `401 Unauthorized` com `Invalid or expired refresh token`. Uma conta sem confirmação há mais de 7 dias retorna `401 Unauthorized` com `You have to confirm your email address before continuing.`.

## Sair

`DELETE /auth/sign_out` revoga o token de atualização enviado no corpo e encerra a sessão. O token de acesso no header é opcional, mas recomendado: quando enviado, é revogado na hora; sem ele, continua válido até expirar, por no máximo 2 horas. Um token de acesso já expirado não impede a saída. Em caso de sucesso, retorna `204 No Content`. Um token de atualização inválido ou expirado retorna `401 Unauthorized`.

```http
DELETE https://api.lpdata.io/auth/sign_out
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "refresh_token": "<refresh_token>"
}
```

Use a nova dupla de tokens após um refresh e descarte os tokens revogados após sair.

## Confirmar o e-mail

O link do e-mail de confirmação abre o dashboard em `https://dashboard.lpdata.io/confirm-email?confirmation_token=<token>`, e o dashboard confirma pela API. Para confirmar por conta própria, envie o token para `GET /auth/confirmation`:

```http
GET https://api.lpdata.io/auth/confirmation?confirmation_token=<token>
Accept: application/json
```

A confirmação retorna `200 OK` com o usuário:

```json
{ "id": 42, "email": "owner@example.com", "created_at": "2026-12-23T20:00:00.000Z", "updated_at": "2026-12-23T20:05:00.000Z" }
```

Um token desconhecido, ou de um e-mail já confirmado, retorna `422 Unprocessable Content` com os erros por campo, sem `errors` em volta. Por exemplo:

```json
{ "confirmation_token": ["is invalid"] }
```

Para receber o link de novo, envie o e-mail para `POST /auth/confirmation`:

```http
POST https://api.lpdata.io/auth/confirmation
Content-Type: application/json

{
  "user": { "email": "owner@example.com" }
}
```

A resposta é sempre `201 Created` com `{}`, tenha o e-mail uma conta ou não. O e-mail só é enviado a uma conta que ainda falta confirmar.

## Redefinir a senha

Quem esqueceu a senha pede um link em `POST /auth/password`:

```http
POST https://api.lpdata.io/auth/password
Content-Type: application/json

{
  "user": { "email": "owner@example.com" }
}
```

A resposta é sempre `201 Created` com `{}`, tenha o e-mail uma conta ou não. O link do e-mail abre o dashboard em `https://dashboard.lpdata.io/reset-password?reset_password_token=<token>`. Ele vale por 6 horas e só pode ser usado uma vez.

Com o token, `PUT /auth/password` define a senha nova:

```http
PUT https://api.lpdata.io/auth/password
Content-Type: application/json

{
  "user": {
    "reset_password_token": "<token>",
    "password": "<nova-senha>",
    "password_confirmation": "<nova-senha>"
  }
}
```

A redefinição retorna `204 No Content`, não faz login e encerra as sessões abertas: os tokens de atualização são revogados, e os tokens de acesso já emitidos valem até expirar, por no máximo 2 horas. Os tokens de API continuam valendo. A conta recebe um e-mail avisando da troca. Um token inválido, vencido ou já usado retorna `422 Unprocessable Content`, com os erros por campo:

```json
{ "errors": { "reset_password_token": ["is invalid"] } }
```

## Trocar o e-mail ou a senha

`PUT /auth` troca o e-mail, a senha ou os dois, com a senha atual em `current_password`. A rota aceita só o token de acesso do login; um token de API recebe `401 Unauthorized`.

```http
PUT https://api.lpdata.io/auth
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "user": {
    "email": "novo@example.com",
    "password": "<nova-senha>",
    "password_confirmation": "<nova-senha>",
    "current_password": "<senha-atual>"
  }
}
```

Envie só os campos que mudam, sempre com `current_password`. A troca retorna `204 No Content`. Uma senha atual errada ou dados inválidos retornam `422 Unprocessable Content`, com os erros por campo em `errors`.

- **E-mail novo:** só vale depois de confirmado. O LPData manda o link de confirmação para o e-mail novo e um aviso para o atual. Até a confirmação, a conta continua com o e-mail atual.
- **Senha nova:** encerra as sessões abertas, como na [redefinição](#redefinir-a-senha), inclusive a que fez a troca. A conta recebe um e-mail avisando da troca.

## Limite de tentativas

As rotas de cadastro, login e refresh, e as que mandam e-mail, limitam as tentativas:

| Rota | Contado por | Limite |
| --- | --- | --- |
| `POST /auth/sign_in` | IP | 10 por minuto |
| `POST /auth/sign_in` | Email, sem diferenciar maiúsculas nem espaços nas pontas | 5 por minuto |
| `POST /auth/sign_up` | IP | 5 por hora |
| `POST /auth/refresh` | IP | 30 por minuto |
| `POST /auth/confirmation` | IP | 10 por minuto |
| `POST /auth/confirmation` | Email, sem diferenciar maiúsculas nem espaços nas pontas | 5 por minuto |
| `POST /auth/password` | IP | 10 por minuto |
| `POST /auth/password` | Email, sem diferenciar maiúsculas nem espaços nas pontas | 5 por minuto |

Toda tentativa conta, inclusive as que dão certo. Ao exceder o limite, a API retorna `429 Too Many Requests` com o header `Retry-After`, em segundos: `60` nos limites por minuto e `3600` no cadastro.

```json
{ "error": "Too many requests" }
```

Espere o tempo do `Retry-After` antes de tentar de novo. Para não esbarrar no limite do refresh, renove o token de acesso quando ele expirar, não a cada requisição.

## Tokens de API

Um token de API é uma credencial de longa duração para máquinas: o [servidor MCP](/mcp-server), o comando de envio de arquivos do agente e os seus scripts. Ele começa com `lpd_`, vale em toda rota autenticada no lugar do token de acesso e dá o mesmo acesso que a sua conta. Ele não expira: deixa de funcionar quando você o revoga.

Crie, liste e revogue tokens de API com o **token de acesso** do login. Um token de API não gerencia tokens de API: essas três rotas o recusam com `403 Forbidden`, para que um token vazado não consiga criar outros nem revogar os seus.

Sem programar, você faz o mesmo na aba **Tokens** do [Dashboard](/dashboard#tokens-de-api).

### Criar um token de API

`POST /auth/api_tokens` recebe um nome que ajuda você a reconhecer o token depois, como o programa ou a máquina que vai usá-lo:

```http
POST https://api.lpdata.io/auth/api_tokens
Authorization: Bearer <access_token>
Content-Type: application/json

{
  "api_token": { "name": "Claude Code no notebook" }
}
```

A resposta é `201 Created`, com o token em `token`:

```json
{
  "api_token": {
    "id": 7,
    "name": "Claude Code no notebook",
    "created_at": "2026-12-02T23:00:00.000Z",
    "last_used_at": null,
    "token": "lpd_<token>"
  }
}
```

<Warning>
O `token` aparece **somente nesta resposta**. O LPData guarda apenas um resumo dele e não consegue mostrá-lo de novo. Copie o token agora e guarde-o num lugar seguro. Se você o perder, revogue-o e crie outro.
</Warning>

Um nome vazio retorna `422 Unprocessable Content`.

Pelo terminal, você faz o login e cria o token assim (o comando precisa do [`jq`](https://jqlang.github.io/jq/)):

```sh
ACCESS_TOKEN=$(curl -s -X POST https://api.lpdata.io/auth/sign_in \
  -H 'Content-Type: application/json' \
  -d '{"user":{"email":"<seu-email>","password":"<sua-senha>"}}' | jq -r .access_token)

curl -s -X POST https://api.lpdata.io/auth/api_tokens \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"api_token":{"name":"Claude Code no notebook"}}'
```

### Usar um token de API

Envie o token de API no header `Authorization`, como o token de acesso:

```http
GET https://api.lpdata.io/auth/me
Authorization: Bearer lpd_<token>
```

Um token de API desconhecido ou revogado retorna `401 Unauthorized`:

```json
{ "error": "Invalid or revoked API token" }
```

O token de API de uma conta sem confirmação há mais de 7 dias também retorna `401 Unauthorized`, com `You have to confirm your email address before continuing.` em `error`.

### Listar os tokens de API

`GET /auth/api_tokens` lista os tokens da sua conta, sem o `token`. `last_used_at` mostra quando cada um foi usado pela última vez, ou `null` se ele nunca foi usado:

```http
GET https://api.lpdata.io/auth/api_tokens
Authorization: Bearer <access_token>
```

```json
{
  "api_tokens": [
    {
      "id": 7,
      "name": "Claude Code no notebook",
      "created_at": "2026-12-02T23:00:00.000Z",
      "last_used_at": "2026-12-03T14:12:09.000Z"
    }
  ]
}
```

### Revogar um token de API

`DELETE /auth/api_tokens/:id` apaga o token. Ele para de funcionar na hora, inclusive numa sessão MCP já aberta. A resposta é `204 No Content`. Um `id` inexistente ou de outra conta retorna `404 Not Found`.

```http
DELETE https://api.lpdata.io/auth/api_tokens/7
Authorization: Bearer <access_token>
```
