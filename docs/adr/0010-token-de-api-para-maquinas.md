# Token de API para máquinas

O LPData tem uma credencial de longa duração para máquinas: o token de API. O dono da conta cria quantos quiser, cada um com um nome, e pode revogar qualquer um sem trocar a senha. O token começa com `lpd_`, não expira e vale o mesmo que a conta, sem escopos nem permissões por token. O banco guarda só o digest SHA-256 do token, com o nome, `created_at` e `last_used_at`; o token em claro aparece uma única vez, na resposta que o cria. Revogar apaga o registro.

Esta decisão sucede a parte de identificação da [ADR 0009](0009-servidor-mcp-como-camada-fina-hospedada.md). O servidor MCP deixa de aceitar `X-LPData-Email` e `X-LPData-Password` e passa a aceitar apenas `Authorization: Bearer <token de API>`. O token de acesso JWT do login não autentica o MCP, porque expira em 2 horas e teria que ser recolocado na configuração do cliente. Conferir um token de API é uma consulta indexada por digest, sem bcrypt, então o cache de sessão por credencial que a ADR 0009 descrevia sai. Sem esse cache, um token revogado para de funcionar já na requisição seguinte, inclusive numa sessão MCP aberta. O resto da ADR 0009 continua valendo: camada fina, uma ferramenta por operação, usuário em `CurrentAttributes`, transporte em processo único e assets fora do MCP.

O comando devolvido por `get_asset_upload_command` envia `$LPDATA_TOKEN` direto no `Authorization` de `POST /assets`, sem `sign_in`. A senha sai do ambiente do shell do agente e da configuração do cliente MCP, e os dois lugares passam a guardar a mesma credencial, revogável.

O token de API vale em toda rota da API que hoje exige autenticação, ao lado do token de acesso JWT. Uma estratégia do Warden reconhece o prefixo `lpd_` e roda antes da estratégia JWT, que continua recebendo os tokens JWT sem mudança. Isso confirma a previsão da [ADR 0008](0008-acesso-pelo-navegador-restrito-ao-dashboard.md) de que integrações fora do navegador usam um token Bearer.

Criar, listar e revogar tokens de API, em `/auth/api_tokens`, exige o token de acesso do login. Essas rotas recusam um token de API com `403 Forbidden`. Assim, um token vazado não consegue criar outros tokens para si nem revogar os do dono para dificultar a reação.

Foram descartados: reusar o token de acesso JWT, que expira em 2 horas; e um blob criptografado com a senha dentro, que parece um token mas não pode ser revogado, não expira e continua exigindo bcrypt a cada sessão.
