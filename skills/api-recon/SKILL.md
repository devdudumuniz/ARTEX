---
name: api-recon
description: Chamar esta skill ao coletar endpoints de API de sites.
---

# API Recon (Reconhecimento de Interfaces Frontend)

Sob a premissa de **autorização prévia**, descobrir o mais completamente possível: **APIs de backend** (caminhos, métodos, parâmetros, corpos de resposta), **rotas de frontend**, **pontos de acionamento de funcionalidades de UI** (Tabs, modais, operações de tabela, etc.).

---

## Limites e Proibições (Leitura obrigatória do Agent · Violação = ultrapassar limites)

Esta skill faz **apenas reconhecimento de superfície de API / parâmetros**, não é fase de descoberta de vulnerabilidades ou exploração de pentest.

### Limites da tarefa

| Escopo | Permitido | Proibido |
|---|---|---|
| **Alvo** | Enumerar path, method, parâmetros, rotas, pontos de acionamento de UI | Vulnerabilidades SQLi/XSS/IDOR/brute-force/fuzz, ataques de modificação de pacotes, operações destrutivas |
| **Autenticação** | Hook + stub/mock para contornar o portão de login **do lado do cliente** | Solicitar ou adivinhar credenciais do usuário; tentar envio real de formulário de login |
| **Runtime** | Hook de interfaces sem credenciais, usar respostas mock para fazer o SPA entrar no shell pós-login | Fluxos que dependem de sessão real de backend para continuar |

### Análise dinâmica sem credenciais (padrão da Phase 3)

1. Via `preload.js` / `runtime_harvest.js` **interceptar e stub** interfaces de bootstrap como login, permissões, menus;
2. Para interfaces de consulta de negócio retornar mock body com **estrutura correta, código de negócio de sucesso, dados podem ser vazios**;
3. Fazer o frontend renderizar a página pós-login mesmo sem backend ou em ambiente 401, disparando mais XHR/fetch/WebSocket;
4. **Dados vazios, tabelas em branco, UI placeholder são esperados** — não migrar para login real ou testes de vulnerabilidade por causa disso.

**Em uma frase**: usar mock para abrir rotas e montagem de componentes do frontend, **apenas registrar requisições outbound**; o que o backend retorna não importa, o que importa é **quais outras interfaces o frontend ainda vai enviar**.

### Proibições rígidas de fluxo

| Proibido | Alternativa |
|---|---|
| Antes de concluir Phase 1, grep/curl/Read do entry principal `index-*.js` para extrair API path | Executar `OUTDIR/harvest_static.py` |
| Escrever manualmente scripts como `extract_apis.py` que substituem o harvest | Modificar `OUTDIR/harvest_static.py` e reexecutar |
| Repetir o mesmo grep/comando após falhar ≥2 vezes | Trocar estratégia: ler tool_logs, modificar harvest, consultar reference |
| Pular os portões A/B e executar diretamente a versão original de `scripts/` | Copiar para OUTDIR e adaptar ao alvo |
| Autenticação real com usuário/senha, OTP, OAuth etc. | stub/mock (ver acima) |
| Pular stub sob pretexto de "obter dados reais", fazer testes de IDOR/injeção | Apenas registrar outbound, dentro do limite de recon |
| Operações irreversíveis como exclusão, exportação de dados sensíveis, escrita em lote | O mesmo vale para cliques de coverage |
| Sem concluir runtime + enumeração dinâmica, afirmar que obteve todas as páginas e interfaces | Ver "Definição de conclusão" ou anotar limitações |
| Sem concluir matriz de acionamento de parâmetros + diff, afirmar que domina todos os parâmetros | Matriz Phase 3b + diff Phase 5 |
| Inferir obrigatório/opcional a partir de uma única amostra de runtime | Diff de múltiplas amostras ou regras de validação/erros reversos |

---

## Modelo de duas camadas + modos de execução

| Camada | Saída | Limite |
|---|---|---|
| **Estática** (JS bundle) | Caminhos completos de endpoint, rascunho de rotas, candidatos a campos de pontos de montagem de payload | Sem método HTTP; parâmetros requerem Phase 1b; perde URLs montadas em runtime |
| **Runtime** (sessão ativa) | Método + body + resposta + URL dinâmica + WS/SSE; diff de múltiplas amostras completa parâmetros | Página precisa renderizar de fato para enviar requisições; amostra única insuficiente para definir obrigatório/opcional |

| Modo de execução | Engine | Aplicável |
|---|---|---|
| **depth** | `runtime_harvest.js` (Puppeteer) | Lista de APIs, METHOD/params/corpo de resposta, WS/SSE, execução em lote reproduzível |
| **coverage** | browser + `preload.js` | Clicar em Tabs/modais/tabelas, cobertura mais profunda de pontos de funcionalidade |
| **both** | Primeiro depth depois coverage | Mais completo, mais demorado |

**Metodologia de parâmetros** (sem script genérico): path via harvest/regex; parâmetros via **expansão de janela por âncora + cadeia de binding de UI + diff de múltiplas amostras + inferência reversa por erros** (receitas de grep em [reference.md](reference.md) seção J).

---

## Definição de conclusão

Só é possível declarar recon concluído quando tudo for atendido:

- [ ] **Estática**: Phase 1 harvest produz `api_static.txt`, `routes.txt`, `js/`
- [ ] **Runtime**: pelo menos depth ou coverage; coverage/both requer **Hook efetivo + ciclo de enumeração dinâmica**
- [ ] **Entrada no shell**: ao acessar path de negócio não é `/login` (atenção a rotas hash)
- [ ] **Parâmetros**: coverage/both conclui matriz de acionamento de parâmetros + `param_samples.json`; Phase 5 mescla `params_merged.json`
- [ ] **Profundidade** (se páginas de módulo em branco): Phase 4 restaura árvore de permissões e reexecuta, até surgir **API de nível module** (não apenas locale/bootstrap)
- [ ] **Entrega**: Phase 5 produz tudo (ver tabela de saídas da Phase 5); `insert_assets` grava ativos de serviços e endpoints

---

## Scripts e portões

`scripts/` são apenas templates de referência, **proibido** executar a versão original diretamente e tratá-la como resultado final.

**Regra**: ler primeiro → adaptar ao alvo → gravar em `OUTDIR` (ex.: `recon/`) → registrar `CHANGES.md`; se não corresponder, reescrever conforme a metodologia, aproveitando apenas a estrutura.

| Portão | Quando | Script de referência → cópia em OUTDIR | Itens comuns a alterar |
|---|---|---|---|
| **A (estática)** | Após Phase 0, **antes** da primeira execução de harvest/spider | `harvest_static.py` / `spider_mpa.py` | **A maioria dos sites roda direto com regex padrão**; alterar regex de endpoint, `publicPath` de webpack/Vite, exclude/cookie de MPA apenas quando manifest/dialeto não corresponder |
| **B (runtime)** | Após Phase 2, antes de executar depth/coverage | `runtime_harvest.js` / `preload.js` + `config.json` | Chaves de Cookie/localStorage, valores de sucesso do neutralize, stubs, regex de login, prefixo de api, hash/history |

**Ordem obrigatória para SPA** (não intercambiável; numeração de Phase tem prioridade sobre "explorar antes de script"):

| Passo | Obrigatório | Proibido |
|---|---|---|
| Após concluir Phase 0 | Próximo Bash = `python3 OUTDIR/harvest_static.py <URL> OUTDIR` | curl/grep/Read do entry principal `index-*.js` (geralmente >500KB) |
| Portão A | Copiar script → pequenas alterações conforme necessário → **executar imediatamente** | Extrair API manualmente antes de decidir se faz harvest |
| Antes de concluir Phase 1 | Validar saída com `wc -l`; em caso de 404 modificar harvest e tentar novamente | Escrever script extract manual; grep repetido em URL não baixada |
| A partir de Phase 1b | grep apenas em `OUTDIR/js/*.js` | Usar bundle principal em vez do harvest |

- ✅ Copiar `harvest_static.py` → (opcional) alterar regex → **executar imediatamente**
- ❌ curl do bundle principal → grep múltiplas vezes → escrever extract temporário → só então harvest
- **MPA**: após Phase 0, próximo Bash = `python3 OUTDIR/spider_mpa.py ...`

---

## Restrições de ferramentas e saída

| Restrição | Descrição |
|---|---|
| Arquivos grandes | `index-*.js` >100KB **proibido** Read/grep no contexto; usar scripts do OUTDIR para processamento em lote |
| Saída de grep | Deve ter `\| head -20` ou `-m 5`; manter no diálogo apenas resumo de paths, não colar trechos do bundle |
| Validação | Usar `wc -l`, `ls \| wc -l`; não Read diretório inteiro |
| Sondagem inicial com regex | Opcional, ≤1 vez, apenas em chunk pequeno ≤50KB ou HTML; estática oficial é o harvest |
| reference | Receitas/templates/troubleshooting em [reference.md](reference.md), não repetir inline o texto completo |

---

## Roteiro de execução

```
Phase 0 classificação + OUTDIR
  → Portão A → Phase 1 harvest (★ executar imediatamente ★)
  → Phase 1b engenharia reversa de parâmetros
  → Phase 2 três portões de autenticação → config.json
  → Portão B → Phase 3 runtime + matriz de parâmetros
  → Phase 4 árvore de permissões (se necessário) → reexecutar Phase 3
  → Phase 5 relatório consolidado + insert_assets inserir em lote todos os ativos de serviços e endpoints de API descobertos, em nenhuma hipótese omitir ativos já descobertos na inserção
```

Marcar em ordem; **não avançar para a próxima Phase sem concluir a anterior**.

1. [ ] **Phase 0**: sondagem inicial SPA/MPA; criar `OUTDIR` → [Phase 0](#phase-0--classificação)
2. [ ] **Portão A + Phase 1**: copiar script → **imediatamente** harvest → validar com `wc -l` → [Phase 1](#phase-1--estática)
3. [ ] **Phase 1b**: expansão de janela por âncora + camada de binding → `param_candidates.json` → [Phase 1b](#phase-1b--engenharia-reversa-de-parâmetros)
4. [ ] **Phase 2**: três portões de autenticação → `config.json` → [Phase 2](#phase-2--três-portões-de-autenticação)
5. [ ] **Portão B**: ajustar scripts de runtime → [Phase 3](#phase-3--runtime)
6. [ ] **Phase 3**: depth / coverage / both; confirmar entrada no shell; matriz de acionamento de parâmetros → `param_samples.json`
7. [ ] **Phase 4** (se necessário): árvore de permissões → patch stubs → reexecutar Phase 3 → [Phase 4](#phase-4--restauração-da-árvore-de-permissões)
8. [ ] **Phase 5**: consolidar saídas + relatório + `insert_assets` → [Phase 5](#phase-5--consolidação-e-relatório)

---

## Phase 0 — Classificação

Obter HTML de entrada, **criar `OUTDIR`** (não alterar `scripts/` dentro da skill):

- **SPA**: shell vazio + `<div id=app>` + chunk → Phase 1–5
- **MPA**: SSR + `<form>`, sem bundle de endpoint → após Portão A:

```bash
python3 recon/spider_mpa.py <BASE_URL> <OUTDIR> [--cookie "session=..."] [--max 300] [--depth 5] [--exclude "logout|delete|destroy"]
```

Produz `forms.txt`, `links.txt`, `api_inline.txt`. Se SPA tiver forms ≈ 0 → mudar para Phase 1.

---

## Phase 1 — Estática

Seguir [Scripts e portões](#scripts-e-portões) · [Restrições de ferramentas e saída](#restrições-de-ferramentas-e-saída).

```bash
python3 recon/harvest_static.py <BASE_URL> <OUTDIR>
```

harvest: parse de HTML script → manifest webpack/Vite → baixar todos os lazy chunks → produzir `js/`, `api_static.txt`, `routes.txt`, `chunkmap.txt`.

```bash
wc -l OUTDIR/api_static.txt OUTDIR/routes.txt
ls OUTDIR/js | wc -l
```

- Número de chunks vs manifest: em caso de 404 modificar harvest e tentar novamente, não fazer curl manual chunk por chunk
- `api_static.txt` muito pequeno → relaxar regex de endpoint dentro do OUTDIR e reexecutar (ver reference)

### Phase 1b — Engenharia reversa de parâmetros

path vem da Phase 1; campos de parâmetros requerem recon separado. Regras de grep em [Restrições de ferramentas e saída](#restrições-de-ferramentas-e-saída).

**Critério de conclusão**: interfaces importantes capazes de responder — nome do campo, local de transmissão, inferência de tipo, se obrigatório, valor de amostra, confiança.

#### 1b.0 — Forma de transmissão

| Forma | Onde estão os parâmetros | Prioridade estática |
|---|---|---|
| REST JSON | body + query | próximo à âncora de path `(params\|data\|body)\s*:\s*\{` |
| GraphQL | `variables` | template gql, `$page: Int` |
| Form tradicional | urlencoded | `<form>`, `FormData` |
| Upload de arquivo | multipart | `FormData.append` |
| Parâmetro de path | `/user/:id` | tabela de rotas + `useParams` / `$route.params` |
| Criptografia/assinatura | empacotado em `sign`/`data` | Hook nos argumentos da função de criptografia (reference seção D) |

Saída: cada interface anotada com `transport: query|json|form|graphql|encrypted`.

#### 1b.1 — Expansão de janela por âncora

Usar path conhecido como âncora, expandir janela para encontrar objeto de montagem de payload:

```bash
grep -n '"/api/user/list"' OUTDIR/js/*.js | head -20
grep -rhoaE '.{0,120}("/api[^"]+").{0,200}' OUTDIR/js/*.js | head -20
grep -rhoaE '(params|data|body|payload)\s*:\s*\{' OUTDIR/js/*.js | head -20
```

| Camada de wrapper | Pista de parâmetros |
|---|---|
| Instância axios | `data` / `params` |
| request unificado | interceptor injeta campos globais |
| Cliente OpenAPI | assinatura de method gerada |
| React Query / SWR | segundo parâmetro do hook |
| Composable Vue | argumentos do composable |

Resíduos de tipo: `yup`/`zod`/rules, `Form.Item name=`, Swagger embutido.

→ `param_candidates.json`: `{ path, fields[], source: "static-callsite", confidence }`

#### 1b.2 — Camada de binding

```
Campo de Form → onFinish/handleSubmit → transform → payload da API
```

| Fonte de binding | Técnica |
|---|---|
| Submit de formulário | seguir submit → transform → API |
| Busca de tabela | `getFieldsValue()` → `params` |
| Rota | `:id` / `?tab=` |
| Interceptor | `tenantId` global, paginação, sign |
| Select de enum | `options` → valores de enum da API |

DevTools call stack a partir de `fetch`/`XHR.send` subindo até a função de montagem de payload.

#### 1b.3 — Três perguntas de montagem de payload (≠ três portões de autenticação da Phase 2)

| Pergunta | O que responder |
|---|---|
| **Montagem** | Onde o payload é construído, vestígios de transform |
| **Validação** | required, pattern, enum |
| **Transmissão** | path / query / body / multipart / headers |

Portão de interceptor (Phase 2) aproveita para ler campos injetados globalmente (Authorization, `X-Tenant-Id`, sign).

#### 1b.4 — Conexão com Phase 3

Campos candidatos vêm da estática/camada de binding; **obrigatório/opcional/dependência condicional** requer matriz de parâmetros da Phase 3 + diff + inferência reversa por erros da Phase 5.

---

## Phase 2 — Três portões de autenticação

grep em `OUTDIR/js/` (com `head`), gravar em `config.json` (receitas em reference):

| Portão | Pergunta | Palavras-chave |
|---|---|---|
| **Portão de renderização** | Como determina que está logado? | `isLogin`, `getToken`, Cookie/localStorage |
| **Portão de interceptor** | O que dispara redirecionamento para `/login`? | `response_code`, `errno`, axios interceptor |
| **Portão de conteúdo** | De onde vêm menus/permissões? | `menu`, `permission`, `role`, `acl`, `routes` |

Proibido tratar nomes de chave de localStorage como credenciais — deve ser confirmado a partir de chunk/cadeia de requisições.

**Saída = Portão B**: conclusões gravadas em `config.json`, e modificar `OUTDIR/runtime_harvest.js` / `preload.js`.

### Phase 2b — Observação de API (opcional)

Usar `preload.js` dentro do OUTDIR para confirmar nomes de chaves de sessão, Authorization, URLs de API aninhadas:

| Configuração | Saída |
|---|---|
| `recordDetail: true` | `__API_RECON_DETAIL__` |
| `observe.xhrHeaders: true` | observação de headers |
| `extractUrlsFromResponse: true` | sub-APIs dentro de respostas |
| `observe.storageReads/cookieReads: true` | preencher config |
| `neutralizeVueRouter: true` | `__API_RECON_ROUTES__` |

Exportação por rodada de coverage: `__API_RECON_LOG__`, `__API_RECON_DETAIL__`, `__API_RECON_ROUTES__`, `__API_RECON_OBSERVE__`.

---

## Phase 3 — Runtime

Deve ter passado pelo Portão B; seguir [Limites e Proibições](#limites-e-proibições-leitura-obrigatória-do-agent--violação--ultrapassar-limites) · estratégia de mock sem credenciais.

Definir em `config.json` `"runtimeMode": "depth" | "coverage" | "both"` (template em reference).

### Hook e stub (compartilhados entre depth + coverage)

| Camada | Escopo | Objetivo |
|---|---|---|
| L1 preciso | stub de auth/permissões/bootstrap | Passar autenticação da primeira tela |
| L2 correção negativa | Todas as respostas JSON | Código de não-logado → sucesso |
| L3 fallback | `/api` etc. não cobertos por L1 | Corpo de sucesso vazio, abrir UI |

- **depth**: fake auth + `forward` altera código de negócio + `stubs`; percorrer `routes` (hash/history); produzir `runtime_api.json`
- **coverage**: injetar `preload.js` em **document-start** (CDP `addScriptToEvaluateOnNewDocument` ou Userscript)

Validação: `window.__API_RECON_PRELOAD__` existe; path de negócio não retorna `/login`.

```bash
cd recon && npm install
node runtime_harvest.js config.json
```

### 3b — Enumeração dinâmica de coverage (obrigatório)

1. Navegação principal/sidebar — clicar em cada item, aguardar rede 1–3s
2. Tab — `role=tab`, `.ant-tabs-tab`
3. Tabela — visualizar/editar/detalhe da primeira linha
4. Barra de ferramentas — exportar, filtrar, criar (**evitar exclusão irreversível**)
5. A cada entrada em módulo — mesclar API/rotas
6. SPA — para paths não cobertos em `routes.txt`, `pushState` controlado (proibido em MPA)

**Matriz de acionamento de parâmetros** (obrigatório): para cada módulo, registrar uma vez por tipo de operação, **diff de múltiplas amostras**:

| Operação | Parâmetros geralmente adicionais |
|---|---|
| Primeira tela de listagem | paginação + filtro padrão |
| Clicar em busca | keyword, filter |
| Filtro avançado | mais optional |
| Criar/editar | entity completo |
| Lote/exportar/ordenar | `ids[]`, `exportType`, `sortField` |

**Sob stub, body/headers outbound ainda são reais** — basear-se na requisição. Gravação → `scan_raw.json`, `param_samples.json`, `api_detail.json`.

- **Vue**: `neutralizeVueRouter: true` + preload em document-start
- **React**: `routes.txt` + cliques na sidebar + `pushState`
- **both**: primeiro 3a depth, depois 3b coverage

---

## Phase 4 — Restauração da árvore de permissões

**Gatilho**: página de módulo em branco / cada rota apenas bootstrap (ex.: locale) → portão de conteúdo não passou.

| Sintoma | Significado |
|---|---|
| Entrada no shell bem-sucedida | Portão de renderização + portão de interceptor passaram |
| Sidebar com itens faltando/clique em branco | shape do stub ou códigos de permissão incompletos |
| API por rota igual e muito pouca | `v-if permission` não passou |
| `routes.txt` muito menor que bundle | precisa completar a partir do módulo auth |

```bash
grep -rhoaE '"/api[^"]*(permission|perm|role|menu|acl)[^"]*"' OUTDIR/js/*.js | sort -u | head -30
grep -rhoaE 'userRouteAuth|getResultTree|routeMap|routeLink|menuList|authList' OUTDIR/js/*.js | head -20
```

Cadeia típica: `role_permissions` (flat codes) + `permissions/all` (tree) → `getResultTree` → `userRouteAuth[CODE].url`.

```bash
python3 recon/extract_route_map.py recon/js recon/
python3 recon/build_perm_tree.py recon/js recon/ --config recon/config.json
```

Saídas intermediárias: `route_map.json`, `userRouteAuth.json`, `permissions_tree.json`, `*_stub.json`, `perm_codes_all.txt`.

Verificação de stub: `response_code` externo consistente com portão de interceptor; flat codes alinhados com tree; `routes` cobre todos os links de `route_map`.

Após atualizar `config.json`, **reexecutar Phase 3**. Para SPA grandes, ajustar `waitUntil`, `routeTimeout`, `perRouteMs` (ver reference seções A3/I).

---

## Phase 5 — Consolidação e relatório

### Tabela de saídas

| Arquivo | Fase | Conteúdo |
|---|---|---|
| `js/`, `api_static.txt`, `routes.txt`, `chunkmap.txt` | 1 | Bundle estático e paths |
| `param_candidates.json` | 1b | Candidatos a campos de parâmetros estáticos |
| `config.json` | 2 | Três portões + configuração de runtime |
| `runtime_api.json` | 3a | Gravação detalhada de depth (incluindo WS/SSE) |
| `param_samples.json`, `scan_raw.json`, `api_detail.json` | 3b | Múltiplas amostras, log de cliques, detail |
| `route_map.json` etc. | 4 | Arquivos intermediários da árvore de permissões (se executado) |
| `params_merged.json` | 5 | Campos de parâmetros consolidados + confiança |
| `api_merged.txt` | 5 | `METHOD /path [params] [static\|runtime\|both]` |
| `site_map.json` | 5 | Rotas, APIs, params, pontos de funcionalidade, limitações |
| **insert_assets** | 5 | Gravar todos os ativos de serviços e endpoints na biblioteca de ativos |

### 5b — Consolidação de parâmetros

Diff a partir de `param_samples.json`, **sem script genérico de consolidação**. Regras de confiança em reference J7 (alta/média/baixa/a disparar).

### 5c — Inferência reversa por erros

Dentro do escopo autorizado, é possível enviar requisições incompletas para ler 400 (**faz parte do recon de parâmetros, não é teste de vulnerabilidade**): `field 'x' is required`, erros de enum etc. Atenção ao wrapper `data`, `variables`, `bizData` antes da criptografia.

O relatório deve indicar: runtimeMode, número de APIs estáticas/runtime, confiança de parâmetros, módulos não cobertos, resumo de `CHANGES.md` em relação aos scripts de referência.

Estrutura sugerida de `site_map.json`:

```json
{
  "site": "https://example.com",
  "runtimeMode": "both",
  "appType": "vue-spa",
  "routeGuardStrategy": ["nav-neutralize", "L1-auth", "L2-patch", "forward"],
  "apisFromStatic": [],
  "apisFromRuntime": [],
  "apis": [],
  "params": [{ "method": "POST", "path": "/api/user/list", "transport": "json", "fields": [] }],
  "frontendRoutes": [],
  "routesVerifiedByClick": [],
  "featuresTriggered": [],
  "limitations": ""
}
```

Mais campos e receitas de grep em [reference.md](reference.md).

---

## Observações gerais

- **Agnóstico a framework**: webpack/Vite/Angular lazy load têm o mesmo método
- **Transporte**: REST/JSON, GraphQL, WebSocket, SSE; gRPC-web fora do escopo
- **SSR**: fetch do cliente pode ser gravado; RSC/Server Actions não totalmente enumeráveis
- **Pontos cegos**: JSVMP, WASM, validação forte HMAC/mTLS → estática + anotar limitações
- **Pontos cegos de parâmetros**: vinculação condicional, hidden params, montagem de payload em WASM → "a disparar"/"inalcançável"
- **Estática é rede de segurança**: quando runtime é bloqueado, estática ainda enumera endpoints

---

## Recursos adicionais

- Receitas de grep, template de `config.json`, troubleshooting, Hook, seção J de engenharia reversa de parâmetros, template de site_map: **[reference.md](reference.md)**
- Caminhos dos scripts de referência na tabela [Scripts e portões](#scripts-e-portões)