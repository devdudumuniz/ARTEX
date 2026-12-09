# api-recon — Manual de Referência

Receitas de Grep, template de `config.json` e solução de problemas. Todos os greps são executados no diretório `js/`. Quando o bundle estiver em uma única linha, pode-se primeiro usar `js-beautify` ou `sed 's/}/}\n/g'`; geralmente um grep bruto com janela de contexto já é suficiente.

## Descrição dos scripts

Todos os arquivos em `scripts/` são **templates de referência** e devem ser ajustados conforme o site-alvo antes da execução. Pontos típicos de ajuste:

| Script | Itens comumente ajustáveis |
|---|---|
| `harvest_static.py` | regex de endpoint, parsing de manifest webpack/Vite, publicPath de micro-frontend, retry/concorrência |
| `runtime_harvest.js` | nomes de campos e valores de sucesso do neutralize, regras de match de stub e estrutura de body, origem de routes, gravação de WS, `waitUntil`/`routeTimeout`/`proxy` |
| `preload.js` | `loginPathRe`, stubs L1, `neutralize.fields`, `apiPattern`, habilitar L3 ou não, `recordDetail`, `observe.*`, `neutralizeVueRouter` |
| `spider_mpa.py` | `--exclude` de links destrutivos, cookie, depth/max, filtro de mesmo domínio |
| `extract_route_map.py` | regex de `routeMap` / `routeLink`, padrão de nomenclatura de KEY |
| `build_perm_tree.py` | parsing de `userRouteAuth`, heurísticas de hierarquia `ROOTS`/`PREFIX_PARENT`, nome do campo externo do stub |
| `config.json` | ponto de entrada unificado para todos os parâmetros específicos do site acima |

Recomenda-se colocar os arquivos ajustados no diretório de trabalho da tarefa (ex.: `recon/`) e indicar no relatório as mudanças específicas em relação aos scripts de referência.

---

## A. As três portas da engenharia reversa

### A1. Porta de renderização — "Como determinar que já está logado?"

```bash
grep -rhoaE '.{0,40}(isLogin|isAuthenticated|loggedIn|hasLogin|requireAuth)\b.{0,80}' js | head
grep -rhoaE 'function (getUser|getToken|getAuth)[0-9]?\([^)]*\)\{.{0,200}' js | head
grep -rhoaE '(localStorage|sessionStorage)\.getItem\("[^"]+"\)' js | sort -u
grep -rhoaE '(Cookies?|cookie)\.(get|load)\("[^"]+"\)' js | sort -u
grep -rhoaE '\batob\(|JSON\.parse\(|jwt|decode' js | head
```

Encontre a cadeia `isLogin = f(getUser())` → `getUser = decode(storage.read(KEY))`, determinando a **chave de armazenamento**, o **contêiner** (Cookie vs localStorage) e a **codificação**:

| Codificação | Forma de forjar no config |
|---|---|
| String em texto plano / `"1"` / token | `"value": "anything-truthy"` |
| `JSON.parse(x)` | `"value": "json:{\"id\":1,\"username\":\"admin\"}"` |
| `JSON.parse(atob(x))` | `"value": "b64json:{\"id\":1,\"username\":\"admin\"}"` |
| JWT | JWT sem assinatura/`alg:none`, ou assinado com chave dentro do bundle |
| Criptografado (SM2/AES/RSA) | Procure chave hardcoded; se a porta de renderização só precisa de um blob decodificável, pode forjar; caso contrário, fallback estático |

→ Escreva em `cookies` / `localStorage`.

### A2. Porta do interceptor — "O que dispara o redirecionamento para /login?"

```bash
grep -rhoaE '.{0,60}(interceptors\.response|axios|request\.use).{0,120}' js | head
grep -rhoaE '.{0,40}(response_code|errcode|errno|\bcode\b|\bret\b|\bstatus\b)\s*[=!]==?\s*[\-0-9]{1,4}.{0,60}' js | head -20
grep -rhoaE '.{0,40}(未登录|请重新登录|登录已过期|unauthorized|登录失效|授权|token.{0,10}invalid).{0,40}' js | head
grep -rhoaE '.{0,30}(location\.href|router\.(push|replace)|navigate)\([^)]*login[^)]*\)' js | head
```

Determine: **nome do campo**, **valor de sucesso** (geralmente `0` ou `200`), **valor de falha que dispara o redirecionamento**. Valide com uma sessão junk:

```bash
curl -sk -X POST -H 'Cookie: <fakekey>=junk' https://target/api/<protected> -d '{}' -H 'Content-Type: application/json'
```

→ Escreva em `neutralize.fields` + `neutralize.success`.

### A3. Porta de conteúdo — "De onde vêm os menus/permissões?"

```bash
grep -rhoaE '"/api[^"]*(permission|perm|role|menu|acl|resource|nav)[^"]*"' js | sort -u
grep -rhoaE '.{0,30}(menus|permissions|menuList|routeList|authList|role_permissions)\b.{0,120}' js | head
grep -rhoaE 'userRouteAuth|getResultTree|routeMap|routeLink|hasPermission|checkAuth' js | head
grep -rhoaE '([A-Z_][A-Z0-9_]*):\{name:"[^"]*",link:"/[^"]+"\}' js | head
```

**Duas camadas de dados** (comum em backoffice corporativo):

| API | Payload típico | Consumidor |
|---|---|---|
| `.../role_permissions` | `{ permissions: string[], role_type }` | Guard de rota, ACL em nível de botão |
| `.../permissions/all` | `tree[{ code, position, children }]` | Renderização do menu lateral |
| `userRouteAuth` no bundle | `{ CODE: { url, name? } }` | code → path do frontend |
| `routeMap` no bundle | `{ KEY: { name, link } }` | Resolução de alias (webpack `o.DASHBOARD`) |

Leia o código do consumidor para confirmar: como `getResultTree(tree, permissions)` filtra, qual campo `v-if` / `hasAuth(code)` verifica.

**Forja manual** (sites pequenos): construa um payload permissivo → `stubs`.

**Restauração completa da árvore de permissões** (sites grandes, sidebar/submódulos ainda em branco): veja a **seção I**.

---

## B. Template de config.json

```json
{
  "baseUrl": "https://target/",
  "runtimeMode": "both",
  "chromium": "/usr/bin/chromium",

  "cookies": [
    { "name": "auth", "value": "b64json:{\"id\":1,\"username\":\"admin\",\"role\":\"admin\",\"func\":{},\"permissions\":[\"*\"]}" }
  ],
  "localStorage": { "token": "faketoken", "isLogin": "1" },

  "neutralize": {
    "fields": ["response_code", "code", "errno", "ret", "status"],
    "success": 0,
    "flags": { "success": true, "message": "ok" }
  },
  "forward": true,
  "loginUrlPattern": "/login",
  "apiPattern": "/api/|/rest/|/graphql",

  "mockTier": "L1+L2",
  "recordDetail": true,
  "observe": {
    "storageReads": false,
    "cookieReads": false,
    "xhrHeaders": true
  },
  "neutralizeVueRouter": true,
  "stubs": [
    {
      "match": "permissions/all|/menu|role_permissions",
      "body": {
        "response_code": 0, "code": 0,
        "data": {
          "permissions": ["*"],
          "menus": [
            { "name": "dashboard", "path": "/dashboard", "show": true, "children": [] },
            { "name": "alert", "path": "/alert", "show": true, "children": [] }
          ]
        }
      }
    }
  ],

  "explore": {
    "clickTabs": true,
    "clickTables": true,
    "pushStateFallback": true,
    "maxMenuItems": 50
  },

  "routes": ["/dashboard", "/alert", "/asset", "/device", "/report", "/config", "/system"],
  "waitMs": 1500, "perRouteMs": 900, "headless": true,
  "waitUntil": "domcontentloaded",
  "routeTimeout": 12000,
  "proxy": "",

  "captureResponses": true, "recordWs": true, "respMax": 600
}
```

Descrição dos campos:
- `runtimeMode`: `depth` (Puppeteer), `coverage` (browser MCP), `both`
- Prefixo de `cookies[].value`: `b64json:` → base64(JSON); `json:` → JSON bruto; sem prefixo → literal
- `forward: true` encaminha requisições reais e reescreve os campos de código; `false` faz stub totalmente offline
- `mockTier`: nível habilitado no preload do modo coverage, ex.: `L1+L2`, `L1+L2+L3`
- `routes` vêm de `routes.txt`; após forjar o menu, o harness anexa automaticamente `<a href>`
- `captureResponses` / `recordWs` só têm efeito no modo depth
- `waitUntil`: para SPAs grandes use `domcontentloaded`, evitando travamento com `networkidle2`
- `routeTimeout`: timeout de `page.goto` por rota (milissegundos)
- `proxy`: `--proxy-server` do Puppeteer; também é possível definir `HTTP_PROXY` / `HTTPS_PROXY`

### B1. Template de stub duplo (role_permissions + permissions/all)

```json
"stubs": [
  {
    "match": "role_permissions",
    "body": {
      "response_code": 0,
      "data": {
        "permissions": ["MONITOR", "MONITOR_ALERT", "THREAT", "ASSETS_RISK"],
        "role_type": "SUPER_ADMIN"
      }
    }
  },
  {
    "match": "permissions/all",
    "body": {
      "response_code": 0,
      "data": [
        {
          "code": "MONITOR",
          "position": 1,
          "children": [
            { "code": "MONITOR_ALERT", "position": 1, "children": [] }
          ]
        }
      ]
    }
  }
]
```

Os nomes dos campos externos (`response_code` / `code` / `data`) devem ser consistentes com a porta do interceptor em A2; `permissions` deve cobrir todos os leaf codes da tree.

---

## C. Modo coverage: configuração do preload

Edite o objeto `CONFIG` no topo de `scripts/preload.js`, ou substitua antes da injeção via CDP:

```javascript
const CONFIG = {
  loginPathRe: /\/(login|signin)(\/|$|\?)/i,
  mockTier: 'L1+L2',
  forward: true,
  recordDetail: true,
  extractUrlsFromResponse: true,
  neutralizeVueRouter: true,
  observe: { storageReads: false, cookieReads: false, xhrHeaders: true },
  neutralize: { fields: ['response_code', 'code'], success: 0 },
  stubs: [ /* 同 config.json stubs */ ],
  apiPattern: /\/(api|apis|v\d+|dev|internal|graphql)\//i,
};
```

Validação: `window.__API_RECON_PRELOAD__ === true` e pathname estável.

Exportar o resultado da gravação:

```javascript
JSON.stringify({
  apis: [...window.__API_RECON_LOG__],
  detail: window.__API_RECON_DETAIL__,
  routes: [...(window.__API_RECON_ROUTES__ || [])],
  observe: window.__API_RECON_OBSERVE__,
}, null, 2)
```

---

## D. Capacidades de Hook do preload / runtime

Capacidades de Hook no navegador embutidas no preload (coverage) e no runtime_harvest (depth) e sua cobertura:

| Capacidade de Hook | Valor para descoberta de API | Cobertura |
|---|---|---|
| Hook fetch / XHR.open | Grava URL/método da requisição | ✅ `recordDetail` + `__API_RECON_LOG__` |
| Hook XHR.setRequestHeader | Descobre headers como Authorization | ✅ `observe.xhrHeaders` |
| Hook de leitura de localStorage/cookie | Confirma nome da chave de sessão | ⚠️ Opcional `observe.storageReads/cookieReads` |
| Obter rotas do Vue | Completa frontendRoutes | ✅ `__API_RECON_ROUTES__` (rotas já carregadas) |
| Neutralização de guard de rota Vue / bloqueio de redirecionamento de login | Abre módulos para disparar APIs | ✅ `neutralizeVueRouter` + neutralização de redirecionamento nativo |
| Obter rotas do React | Complementa rotas | ⚠️ Estático + clique; sem Hook dedicado |
| Bloqueio de redirecionamento de página (path de login) | Permanece na página para análise | ⚠️ Bloqueia apenas path de login, evitando bloquear navegação de negócio |
| Hook de biblioteca de criptografia (CryptoJS/SM etc.) | Parâmetros criptografados → body de API em texto plano | ❌ É necessário hookar manualmente os argumentos da função de criptografia; conclusão vai no config |
| Bypass de anti-debug | Caso contrário o runtime não grava APIs | ❌ Tratamento manual necessário; estático ainda funciona |

---

## E. Regex de extração de endpoint (quando o estático é escasso)

Relaxe `extract_endpoints` em `harvest_static.py`, ou faça manualmente:

```bash
grep -rhoaE '"/[a-z][A-Za-z0-9_/\-]{3,}"' js | sort -u
grep -rhoaE '/api/[a-zA-Z0-9_./-]+' js | sort -u
```

---

## F. Solução de problemas

| Sintoma | Causa → Tratamento |
|---|---|
| Poucas APIs estáticas | Dialeto de endpoint não corresponde → relaxe a regex (seção D) |
| Número de chunks ≪ manifest | Chunks apenas CSS ou não implantados; 404 já foi retentado |
| Runtime ainda mostra página de login | Porta de renderização errada → revise A1: nome da chave, contêiner, codificação, domain |
| Entra no shell mas módulos em branco | Porta de conteúdo → forje o menu (A3); o path em `routes` pode estar errado |
| Cada rota só tem bootstrap/locale | Códigos de permissão incompletos → restauração da árvore de permissões na seção I; verifique o stub duplo `role_permissions` + `permissions/all` |
| Sidebar tem itens mas subpáginas em branco | Tree sem nós intermediários ou code inconsistente com `userRouteAuth` |
| Toda API redireciona para login | Porta do interceptor → confirme `neutralize`; campos aninhados exigem estender a lógica de walk |
| 0 frames de WS | Requer interação do usuário para subscribe; aumente `perRouteMs` |
| Corpo da resposta vazio | Só há resposta real com `forward: true` |
| Chromium ausente | Instale chromium ou defina `config.chromium` / `CHROMIUM` |
| Muitos mocks mas ainda volta ao login | Hook tardio ou falta de setter de `location.href` → document-start + preload |
| Listas todas vazias | Array vazio no L3 é normal; continue clicando em Tab/configurações/detalhes |
| Confundir Redux action com rota | Filtre paths internos contendo get/set/change/clear/toggle/upload |
| Vue ainda redireciona para login | preload não é document-start → mude o momento de injeção; ou limpe o guard manualmente com `neutralizeVueRouter: false` |
| URL na resposta mas não no log | Ative `extractUrlsFromResponse`; ou extraia manualmente de `__API_RECON_DETAIL__` |
| Não sabe o nome do header Authorization | Ative `observe.xhrHeaders` ou veja os headers da requisição no DevTools |
| Runtime muito lento / timeout | Mude para `waitUntil: domcontentloaded`; reduza `routeTimeout`; não use `networkidle2` |
| Falha de conexão do proxy | Verifique `proxy` / variáveis de ambiente; porta do proxy do Puppeteer igual à do curl |

---

## G. Alvos hardened

Quando o servidor valida a sessão progressivamente (cookie assinado não forjável, menu renderizado no servidor e não stubável), o runtime trava no shell. Comportamento esperado:

- **O estático é suficiente para enumeração de endpoints** — os paths dos módulos estão no código
- Se a autorização permitir, rode o mesmo harness com **sessão real**: `forward: true`, sem necessidade de neutralize, capturando methods/params/responses reais

---

## H. Checklist de tarefa única

1. Confirme o escopo de autorização
2. **Leia** `scripts/harvest_static.py` → ajuste conforme o alvo → execute → revise `api_static.txt`, `routes.txt`
3. **Phase 1b**: expansão de janela por âncora de path + camada de binding → `param_candidates.json` (seção J)
4. Engenharia reversa A1/A2/A3 → escreva o `config.json` específico do site
5. **Leia e ajuste** `runtime_harvest.js` / `preload.js` antes de executar
6. `runtimeMode=depth`: `npm install` → execute o script harvest ajustado
7. `runtimeMode=coverage/both`: injete o preload ajustado em document-start → enumeração dinâmica via browser MCP + **matriz de disparo de parâmetros**
8. Módulos não renderizam → **restauração da árvore de permissões na seção I** → patch dos stubs → reexecute
9. Diff de múltiplas amostras de parâmetros + inferência por erro → `params_merged.json`
10. Mescle → `site_map.json` + `api_merged.txt`, indicando honestamente cobertura, lacunas e pontos de alteração nos scripts

---

## I. Restauração da árvore de permissões (aprofundamento da Phase 4)

Use quando a forja simples de `menus: [{ path, show: true }]` não funciona e os submódulos ainda não montam.

### I1. Localizar o módulo de auth

```bash
grep -l 'userRouteAuth' js/*.js
grep -l 'routeMap\|routeLink' js/*.js
grep -rhoaE 'getResultTree|role_permissions|permissions/all' js | head
```

Registre: **path da API de permissões**, **nome do campo de resposta**, **nome do arquivo do chunk consumidor**.

### I2. Extrair routeMap

```bash
python3 scripts/extract_route_map.py recon/js recon/
# 产出 recon/route_map.json
```

Se `[!] no routeMap pattern found`: relaxe a regex em `extract_route_map.py`, ou faça grep manual:

```bash
grep -rhoaE '([A-Z_][A-Z0-9_]*):\{name:"[^"]*",link:"/[^"]+"\}' js | head -20
```

### I3. Construir a árvore de permissões + stub

```bash
python3 scripts/build_perm_tree.py recon/js recon/ --config recon/config.json
```

Lógica do script:
1. Faz parsing de `userRouteAuth={MONITOR:{url:...},...}` (incluindo alias webpack `He=o.DASHBOARD`)
2. Usa `route_map.json` para resolver alias → path real
3. Infere o parent pelo prefixo do code (`MONITOR_ALERT` → `MONITOR`)
4. Gera `permissions_tree.json`, `permissions_all_stub.json`, `role_permissions_stub.json`
5. Com `--config`, grava automaticamente em `stubs` do `config.json` e expande `routes`

**Ajuste conforme o alvo** (no topo do script):
- `DEFAULT_ROOTS`: lista de codes de módulos de nível superior
- `DEFAULT_PREFIX_PARENT`: mapeamento `PREFIX_` → parent
- `DEFAULT_EXTRA_PARENT`: nós órfãos sem relação de prefixo

### I4. Validar consistência dos stubs

```bash
# permissions 数量应 ≈ userRouteAuth 条目数
wc -l recon/perm_codes_all.txt
# routes 应覆盖 route_map 全部 link
python3 -c "import json; m=json.load(open('recon/route_map.json')); r=set(json.load(open('recon/config.json'))['routes']); print('missing', [v['link'] for v in m.values() if v['link'] not in r])"
```

### I5. Reexecutar o runtime e comparar

```bash
node recon/runtime_harvest.js recon/config.json
# 对比 forge 前后 runtime_api.json 条数；检查 /attack、/asset 等是否出现模块 API
```

| Antes da forja | Depois da forja (sucesso) |
|---|---|
| Mesmas 3–5 entradas de bootstrap por rota | Rotas diferentes disparam APIs de módulos diferentes |
| Apenas `/api/locale/language` | Aparecem endpoints de módulo `/api/web/...` |
| Poucas rotas em `routes.txt` | `routes` 80–110+ vindas do route_map |

### I6. Se ainda falhar

- **Modo coverage**: clique na sidebar + Tab; o gating de permissão pode só requisitar após interação
- **Campos do stub**: compare o nesting da API real (curl + sessão real) com o do stub
- **Guards adicionais**: grep por `hasPermission|checkRole|func.` e outras verificações em nível de botão, expandindo `role_permissions.permissions`
- **Fallback estático**: os paths de API dos módulos ainda estão em `api_static.txt`; o runtime só complementa METHOD/body; parâmetros preservados em `param_candidates.json` + amostras gravadas

---

## J. Engenharia reversa de parâmetros (Phase 1b / 5b / 5c)

**Metodologia, não script genérico.** Para achar paths use regex; para achar parâmetros use expansão de janela por âncora + cadeia de binding de UI + diff de múltiplas amostras + inferência por erro.

### J1. Expansão de janela por âncora — encontrar o objeto de montagem a partir do path

```bash
# 以 Phase 1 已知 path 为锚
grep -n '"/api/user/list"' js/*.js
grep -rhoaE '.{0,120}("/api[^"]+").{0,200}' js | head
grep -rhoaE '(params|data|body|payload)\s*:\s*\{' js | head
grep -rhoaE '(get|post|put|delete|patch)\([^,]+,\s*\{' js | head
```

### J2. Camada de encapsulamento e forma de transporte

```bash
# axios / 统一 request
grep -rhoaE '(axios|request)\.(get|post|put|delete|patch)\(' js | head
grep -rhoaE 'interceptors\.(request|response)' js | head

# GraphQL
grep -rhoaE '(query|mutation)\s+\w+|gql`|graphql\(' js | head
grep -rhoaE '\$[a-zA-Z_]+\s*:\s*(Int|String|Boolean|\[)' js | head

# FormData / multipart
grep -rhoaE 'FormData|\.append\(' js | head

# 路径参数
grep -rhoaE 'path:\s*"/[^"]*:[^"]+"' js | head
grep -rhoaE 'useParams|route\.params|\$route\.params' js | head
```

### J3. Porta de validação — obrigatório / formato / enum

```bash
grep -rhoaE '(required|message|pattern|enum|validator)\s*:' js | head
grep -rhoaE 'yup\.|zod\.|async-validator|Form\.Item|a-form-item|el-form-item' js | head
grep -rhoaE 'rules\s*:\s*\[|name:\s*["\'][a-zA-Z_]+["\']' js | head
grep -rhoaE 'label.*value|options\s*:\s*\[' js | head
```

### J4. Camada de binding — formulário → API

```bash
grep -rhoaE 'onFinish|handleSubmit|getFieldsValue|validateFields' js | head
grep -rhoaE '(pick|omit|transform|dayjs|moment)\(' js | head
```

Complemento no runtime: DevTools → Network → requisição → **Initiator** (call stack), subindo de `fetch`/`send` até a função de montagem.

### J5. Parâmetros criptografados

```bash
grep -rhoaE 'encrypt|decrypt|sign|CryptoJS|sm2|sm3|sm4|RSA|AES' js | head
```

**Não adivinhe campos sobre o texto cifrado** — hooke os **argumentos** da função de criptografia e grave o payload em texto plano antes da criptografia; a conclusão vai em `config.json` / `param_candidates.json`.

### J6. Matriz de disparo de parâmetros (obrigatório na Phase 3)

Para cada módulo, grave uma vez por operação e faça diff de body/query da requisição:

| Operação | Foco |
|---|---|
| Primeira tela da lista | Valores padrão de paginação |
| Busca | keyword, filters |
| Filtro avançado | Campos opcionais |
| Criar/editar | Entidade completa |
| Lote/exportar | `ids[]`, `exportType` |
| Ordenar/paginar | `sortField`, `order` |

Gere `param_samples.json`: `[{ "path", "method", "action": "search", "body", "query", "headers" }]`

### J7. Regras de confiança

| Confiança | Condição |
|---|---|
| **Alta** | callsite estático + runtime com ≥2 amostras consistentes |
| **Média** | Apenas estático, ou apenas 1 execução de runtime |
| **Baixa** | Inferência por resposta/erro, sem segunda validação |
| **A disparar** | Campo conhecido estaticamente, UI/permissão não alcançou |

### J8. Configuração rápida por cenário

| Cenário | Ordem |
|---|---|
| Página de lista REST | J1 objeto de montagem → J6 quatro diffs → J3 rules |
| Formulário criar/editar | J3 Form name → J4 cadeia de submit → runtime submit + deixar em branco de propósito para ver 400 |
| GraphQL | J2 declaração de variables → runtime grava variables de cada operation |
| Body criptografado | J5 hook dos argumentos → campos antes da criptografia são os params reais |

### J9. Mapeamento com as fases do api-recon

| api-recon | Recon de parâmetros |
|---|---|
| Phase 1 estático | J1 expansão de janela por âncora |
| Phase 2 A2 interceptor | Campos injetados globalmente (tenantId, sign) |
| Phase 3 runtime | J6 matriz de disparo + `param_samples.json` |
| Phase 4 árvore de permissões | Formulários de módulos diferentes diferem → só com permissão suficiente dispara todos os campos |
| Phase 5 merge | `params_merged.json` + confiança; não determine obrigatoriedade com uma única amostra |

### J10. Solução de problemas

| Sintoma | Tratamento |
|---|---|
| Campo existe no estático mas nunca aparece no runtime | Marque como "a disparar"; complete a árvore de permissões / clique em filtro avançado / acione cada option de select encadeado |
| Mesmo path com formatos de body diferentes | Normal — registre por `action`, não force a fusão de schema |
| Resposta do stub é falsa mas quer ver params | **Olhe o body/headers da requisição outbound**, não infira a partir da resposta do stub |
| 400 reporta campo aninhado | Atenção ao encapsulamento externo `data`/`bizData`/`variables` |
| GraphQL só mostra nome da operation | Expanda o JSON de `variables`; procure `$var: Type` no estático |

---