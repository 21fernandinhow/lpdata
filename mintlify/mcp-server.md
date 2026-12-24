---
title: Servidor MCP
description: Conecte o Claude Code ou outro cliente MCP ao servidor MCP do LPData em https://api.lpdata.io/mcp para criar e editar landing pages conversando com um agente.
---

# Gerencie o conteúdo por um agente

O LPData expõe as operações de gerenciamento como um servidor [MCP](https://modelcontextprotocol.io) hospedado junto da API, em `https://api.lpdata.io/mcp`. Um agente conectado a ele cria landing pages, escreve o Documento de Conteúdo, envia arquivos e confere a leitura pública sem que você monte chamadas HTTP à mão.

Não há nada para instalar: você adiciona uma URL e um token de API ao seu cliente MCP.

Esta página é para quem **desenvolve** a landing page. As ferramentas são as mesmas operações descritas em [Landing Pages](/landing-pages) e [Assets](/assets), uma ferramenta por operação.

## Crie um token de API

O servidor identifica você por um [token de API](/authentication#tokens-de-api), enviado no header `Authorization: Bearer <token>`. O token dá o mesmo acesso que a sua conta, não expira e pode ser revogado a qualquer momento sem trocar a sua senha.

O jeito mais simples é pelo [Dashboard](/dashboard#tokens-de-api): na aba **Tokens**, clique em **Novo token**. Dê a ele um nome que identifique onde ele vai ficar, como `Claude Code no notebook`, e copie o token: ele aparece uma única vez.

Pela API, crie o token com o token de acesso do login, como mostra [Criar um token de API](/authentication#criar-um-token-de-api), e copie o `token` da resposta.

## Adicione o servidor ao seu cliente MCP

Grave o token **literal**, num arquivo de configuração fora do repositório. No Claude Code:

```sh
claude mcp add --transport http lpdata https://api.lpdata.io/mcp \
  -H "Authorization: Bearer lpd_<seu-token>"

claude mcp get lpdata   # deve responder ✔ Connected
```

Isso grava em escopo local, no `~/.claude.json`. Em qualquer outro cliente, o equivalente é a mesma URL com o mesmo header:

```json
{
  "mcpServers": {
    "lpdata": {
      "type": "http",
      "url": "https://api.lpdata.io/mcp",
      "headers": {
        "Authorization": "Bearer lpd_<seu-token>"
      }
    }
  }
}
```

<Warning>
Esse arquivo passa a conter o seu token de API. Guarde-o fora do repositório e **não versione**. Se ele vazar, [revogue o token](/authentication#revogar-um-token-de-api): ele para de funcionar na hora.
</Warning>

### Por que não usar `${LPDATA_TOKEN}` na configuração

Referenciar variáveis de ambiente na configuração parece mais seguro, e funciona — desde que o cliente MCP herde o ambiente do seu shell. Um cliente aberto pelo ícone do aplicativo ou por uma extensão de editor **não lê o seu `~/.zshrc`**: a variável chega vazia e a conexão falha.

O sintoma é traiçoeiro porque depende de como você abriu o programa: funciona quando você abre pelo terminal e falha quando abre pelo ícone, o que parece intermitência sem causa. Por isso o token literal, fora do repositório, é o caminho recomendado.

O token diz **quem** está chamando: cada pessoa cria o seu e enxerga apenas as próprias Landing Pages e Assets. Não existe ferramenta de login, logout ou refresh, e o servidor nunca devolve o token ao agente.

Peça ao agente para chamar `check_connection`. Ele responde com o `id` e o e-mail da conta, o que confirma que o token chegou ao servidor.

## Prepare o shell antes de enviar arquivos

O envio de Assets não passa pelo MCP: `get_asset_upload_command` devolve um comando que o **agente executa no shell dele**, e esse comando lê o token do ambiente. Registrar o servidor com o token literal resolve a conexão, mas não coloca o token no shell.

Defina a variável no shell em que o agente roda comandos. Pode ser o mesmo token da configuração:

```sh
export LPDATA_TOKEN="lpd_<seu-token>"
export LPDATA_URL="https://api.lpdata.io"
```

`LPDATA_URL` é opcional e assume `https://api.lpdata.io` quando não está definida. Confirme que o token chegou, pedindo ao agente para rodar:

```sh
printenv LPDATA_TOKEN
```

<Warning>
Com `LPDATA_TOKEN` vazio, o envio sai sem token e recebe `401` com `You need to sign in or sign up before continuing`. Essa mensagem indica variável vazia, não token revogado. Um token errado ou revogado recebe `401` com `Invalid or revoked API token`.
</Warning>

## Ferramentas

| Ferramenta | O que faz |
| --- | --- |
| `check_connection` | Devolve a conta autenticada. Carrega o contrato do Documento de Conteúdo na descrição |
| `create_landing_page` | Cria uma Landing Page com `name`, `current_data` e `allowed_hosts` |
| `list_landing_pages` | Lista as Landing Pages da conta, sem o `current_data` |
| `get_landing_page` | Devolve uma Landing Page própria, com o `current_data` |
| `update_landing_page` | Atualiza `name`, `current_data` ou `allowed_hosts`; o que você omite fica como está |
| `delete_landing_page` | Remove uma Landing Page |
| `get_public_content` | Lê o Documento de Conteúdo por `public_id`, cru, como a Aplicação Consumidora recebe. Não tem o [limite de leituras](/public-content#limite-de-leituras) do endpoint público, porque o token de API já identifica quem chama |
| `list_assets` | Lista os Assets da conta com `public_url` |
| `get_asset_upload_command` | Monta o comando de shell que envia um arquivo |
| `delete_asset` | Remove um Asset |

Use o `id` nas ferramentas de gerenciamento e o `public_id` em `get_public_content`; os dois identificadores não são intercambiáveis.

## O contrato do Documento de Conteúdo

O agente recebe este contrato na descrição de `check_connection`, então não precisa consultar esta página para escrever um documento válido. Ele está aqui para você conferir o que o agente produziu.

- `current_data` é um JSON não nulo; objetos e arrays aninham à vontade e podem estar vazios.
- Um valor primitivo não pode aparecer solto em um objeto ou em um array. Toda folha é um Campo Editável.
- Um Campo Editável é um objeto com **as duas** chaves `value` e `type`. Só uma delas é inválido.
- `string`, `text`, `url`, `hosted_file` e `external_file` recebem string; `number` recebe número; `boolean` recebe `true` ou `false`.
- `hosted_file` e `external_file` guardam a URL diretamente em `value`.
- Chaves além de `value` e `type` são aceitas; é assim que o `dashboard_config` trafega.

```json
{
  "hero": {
    "title": { "value": "Bem-vindo", "type": "string" },
    "cta_url": { "value": "https://exemplo.com", "type": "url" }
  },
  "features": [
    { "name": { "value": "Rápido", "type": "string" } }
  ]
}
```

Enviar `{ "features": ["Rápido"] }` é recusado, porque `"Rápido"` é uma string solta dentro de um array:

```text
Current data contains a value outside an editable field at $.features[0]
```

O servidor MCP não valida nem corrige o documento: quem recusa é a API, e o agente recebe a mensagem inteira, com o caminho do campo.

## Envie um arquivo

O servidor é remoto e não lê o disco da sua máquina, então ele não transfere bytes. `get_asset_upload_command` devolve o comando que o agente executa no shell dele:

```sh
FILE='/caminho/do/hero.webp'

curl -s -X POST "${LPDATA_URL:-https://api.lpdata.io}/assets" \
  -H "Authorization: Bearer $LPDATA_TOKEN" -F "asset[file]=@$FILE"
```

O shell é quem expande `$LPDATA_TOKEN`: o agente escreve o comando, mas nunca vê o token. Execute o comando como está. Se ele responder `401`, volte a [preparar o shell](#prepare-o-shell-antes-de-enviar-arquivos).

A resposta traz a `public_url` do Asset. Use essa URL como `value` de um Campo Editável do tipo `hosted_file`.

## Um fluxo completo

1. `check_connection` confirma a conta.
2. `create_landing_page` cria a página com o Documento de Conteúdo inicial e devolve o `id` e o `public_id`.
3. `get_asset_upload_command` monta o comando; o agente o executa e obtém a `public_url` da imagem.
4. `update_landing_page` grava o documento com a `public_url` em um campo `hosted_file`.
5. `get_public_content` lê pelo `public_id` e mostra exatamente o que a Aplicação Consumidora vai receber.

Lembre que `current_data` é sempre substituído por inteiro: para mudar um campo, o agente envia o documento completo com aquele campo alterado. O LPData não guarda histórico do documento.

## Erros

O servidor repassa os erros da API sem reformular.

| Situação | O que o agente recebe |
| --- | --- |
| Token de API ausente, inválido ou revogado | `401 Unauthorized` dizendo para enviar um token de API válido em `Authorization: Bearer <token>` |
| Conta sem confirmação de e-mail há mais de 7 dias | `401 Unauthorized` dizendo para confirmar o e-mail da conta |
| Documento fora do contrato | A lista de mensagens de validação, cada uma com o caminho do campo |
| `id` ou `public_id` inexistente, ou recurso de outra conta | `Landing page not found` ou `Asset not found` |
