# LPData

API Rails para gerenciar landing pages, documentos de conteudo e assets.

## Documentacao

A documentacao publica da API, em portugues e ingles, esta em
[lpdata.io](https://lpdata.io). As paginas ficam em `mintlify/` e sao
publicadas pelo Mintlify a partir deste repositorio.

## Desenvolvimento local

Requisitos: Ruby na versao indicada em `.ruby-version` e PostgreSQL.

```sh
bin/setup
bin/rails server
```

Os testes podem ser executados com:

```sh
bin/rails test
```

## Deploy no Railway

Adicione um servico PostgreSQL ao projeto Railway e conecte este repositorio ao
servico da aplicacao. O `Procfile` fixa o processo web em `production`; sem
isso, um valor incorreto de `RAILS_ENV` pode fazer o Rails tentar carregar um
ambiente inexistente.

Configure estas variaveis no servico da aplicacao:

```text
RAILS_ENV=production
SECRET_KEY_BASE=<uma chave aleatoria longa>
DEVISE_JWT_SECRET_KEY=<outra chave aleatoria longa>
LPDATA_CORS_ORIGINS=https://dashboard.lpdata.io
RESEND_API_KEY=<chave de API do Resend>
```

A API envia e-mail pelo Resend, de `nao-responda@lpdata.io`: confirmacao de
e-mail, redefinicao de senha e avisos de troca. O dominio `lpdata.io` precisa
estar verificado no Resend. Sem `RESEND_API_KEY`, cada envio falha com erro.
Em desenvolvimento o envio tambem e real: mande so para os seus e-mails ou para
`delivered@resend.dev`. Os testes nunca enviam.

Os links dos e-mails abrem o dashboard, em `https://dashboard.lpdata.io` por
padrao. `LPDATA_DASHBOARD_URL` troca esse endereco; em desenvolvimento o padrao
e `http://localhost:5173`.

`LPDATA_CORS_ORIGINS` lista, separadas por virgula, as origens que podem
chamar as rotas autenticadas pelo navegador. Em producao, somente o dashboard.
A leitura publica aceita qualquer origem, e chamadas fora do navegador nao
dependem dessa variavel (veja o ADR 0008).

O Railway fornece `DATABASE_URL` automaticamente quando o PostgreSQL esta
conectado ao servico. Gere as duas chaves localmente com `bin/rails secret` e
adicione os valores diretamente nas variaveis do Railway; elas nao devem ser
commitadas.

Depois do primeiro deploy, execute as migracoes pelo shell do servico:

```sh
bin/rails db:prepare
```
