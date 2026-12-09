---

## name: scopesentry-mcp
description: Gerenciar a plataforma de varredura de segurança via ScopeSentry MCP (projetos, tarefas, templates, ativos, nós). Usar quando o usuário mencionar ScopeSentry, MCP, API Key, tarefas de varredura, consulta de ativos.

# Guia de uso do ScopeSentry MCP

Destinado a usuários de uma **instância do ScopeSentry já implantada**. Conecte-se à plataforma via Cursor (ou outro cliente MCP), sem necessidade de código-fonte local.

## 1. Preparação

### 1.1 Confirmar que o serviço está acessível

- Interface Web padrão: `http://<host>`
- Endpoint MCP: `http://<host>/mcp` (se houver proxy reverso ou proxy de frontend, use o endereço real de `/mcp`)

### 1.2 Criar API Key

1. Faça login na interface Web do ScopeSentry pelo navegador
2. Acesse a página de gerenciamento de **API Key** para criar uma chave (ou crie via interface fornecida pelo administrador)
3. Salve a string `ssk_...` retornada (**exibida apenas uma vez**)

### 1.3 Configurar o Cursor MCP

Cursor → Settings → MCP → Adicionar servidor:

```json
{
  "mcpServers": {
    "scopesentry": {
      "url": "http://<seu_host>:8082/mcp",
      "headers": {
        "X-API-Key": "ssk_sua_chave"
      }
    }
  }
}
```

Também é possível usar: `Authorization: Bearer ssk_sua_chave`

Após configurar, reinicie o MCP ou recarregue o Cursor e confirme que ferramentas como `list_projects`, `list_assets` aparecem na lista.

---

## 2. Visão geral das ferramentas


| Ferramenta             | Finalidade                                          |
| ---------------------- | --------------------------------------------------- |
| `list_projects`        | Árvore de projetos agrupada por tag (inclui ID do projeto) |
| `list_projects_data`   | Lista paginada de projetos, com busca por nome      |
| `get_project`          | Detalhes do projeto                                 |
| `create_project`       | Criar novo projeto                                  |
| `list_tasks`           | Lista de tarefas de varredura                       |
| `get_task`             | Detalhes da tarefa                                  |
| `list_scan_templates`  | Lista de templates de varredura                     |
| `get_scan_template`    | Detalhes do template                                |
| `list_plugin_modules`  | Nomes dos módulos do pipeline de varredura          |
| `list_plugins`         | Plugins disponíveis (inclui hash, parâmetros padrão) |
| `create_scan_template` | Criar template de varredura                         |
| `create_scan_task`     | Criar tarefa de varredura                           |
| `list_assets`          | Consultar ativos de vários tipos (lista paginada)   |
| `count_assets`         | Contar ativos (`/api/assets/common/total`)          |
| `get_asset_detail`     | Detalhes de ativo ou vulnerabilidade                |
| `add_asset_tag`        | Adicionar tag a um ativo                            |
| `list_nodes`           | Lista de nós de varredura                           |


Os parâmetros de cada ferramenta seguem a descrição (schema) da ferramenta MCP; a sintaxe de search e filter de `list_assets` / `count_assets` é a mesma — antes de consultar ativos, leia a description de `list_assets`.

Quando precisar saber "quantos registros no total", use `count_assets` (corresponde à interface de total da paginação Web), sem precisar paginar repetidamente com `list_assets` só para contar.

---

## 3. Fluxos de trabalho comuns

### 3.1 Consultar ativos por projeto

Quando o usuário ou o contexto **já tiver condição de projeto**, inclua preferencialmente `filter.project` para reduzir o escopo, evitando dados excessivos entre projetos que tornam a resposta lenta. Se não houver projeto definido, não é obrigatório adicionar filtro de projeto.

1. `list_projects` ou `list_projects_data` para obter o **ObjectID** do projeto alvo (`id` / `children[].value`)
2. `list_assets` passando `filter.project` (**deve ser o ID, não o nome em chinês do projeto**)

```json
{
  "asset_type": "asset",
  "pageIndex": 1,
  "pageSize": 20,
  "search": "domain=^example.com",
  "filter": {
    "project": ["<ObjectID do projeto>"]
  }
}
```

### 3.2 Criar tarefa de varredura

1. `list_nodes` para obter os nomes dos nós online
2. `list_scan_templates` ou `create_scan_template` para obter o **ObjectID** do template
3. `create_scan_task`: `name` e `node` são obrigatórios; `template` recebe o ID do template (não o nome)

**Origem do alvo `targetSource` (igual ao Web):**

| targetSource | Descrição | Parâmetros obrigatórios |
| --- | --- | --- |
| `general` | Inserir alvo diretamente | `target` |
| `project` | Ler alvos do projeto | `project` (array de ObjectID de projeto) |
| `asset` | Buscar na biblioteca de ativos Web | `search`; opcional `project`, `filter`, `targetNumber` |
| `RootDomain` | Buscar na biblioteca de domínios raiz | `search`; opcional `project`, `filter`, `targetNumber` |
| `subdomain` | Buscar na biblioteca de subdomínios | `search`; opcional `project`, `filter`, `targetNumber` |
| `UrlScan` | Buscar nos resultados de varredura de URL | `search`; opcional `project`, `filter`, `targetNumber` |
| `*Source` (ex.: `subdomainSource`) | Criar a partir de "selecionar/buscar" na página de ativos | `targetTp=search` usa `search`; `targetTp=select` usa `targetIds` |

**Exemplo — varrer domínios raiz diretamente:**

```json
{
  "name": "example-coleta-de-subdominios",
  "node": ["node-1"],
  "template": "<ObjectID do template>",
  "targetSource": "general",
  "target": "example.com\nfoo.com",
  "project": ["<ObjectID do projeto>"]
}
```

**Exemplo — continuar varredura a partir da biblioteca de subdomínios (filtrando pelo nome da tarefa anterior):**

```json
{
  "name": "example-portas-e-vulnerabilidades",
  "node": ["node-1"],
  "template": "<ObjectID do template de módulos seguintes>",
  "targetSource": "subdomain",
  "search": "task==\"example-coleta-de-subdominios\"",
  "project": ["<ObjectID do projeto>"]
}
```

### 3.3 Coleta completa de informações de domínio raiz (duas fases recomendado)

Quando a entrada for um **domínio raiz** e você for realizar **coleta completa de informações**, recomenda-se dividir em duas varreduras, em vez de executar todo o pipeline de uma vez.

**Motivo:** tarefas distribuídas são despachadas por **alvo individual**. Quando o domínio raiz é o alvo, após um nó receber esse domínio raiz, os subdomínios descobertos nesse nó também continuarão executando os módulos seguintes nesse mesmo nó, o que facilita desequilíbrio de carga, lentidão e erros.

**Melhores práticas:**

1. **Primeira fase — apenas coleta de subdomínios**
   - `targetSource`: `general`
   - `target`: todos os domínios raiz (várias linhas)
   - Template: habilitar apenas `SubdomainScan`, `SubdomainSecurity` (varredura de subdomínios + takeover de subdomínios)
   - Use `get_task` para aguardar a conclusão da tarefa

2. **Segunda fase — módulos seguintes**
   - `targetSource`: `subdomain`
   - `search`: `task=="<nome da tarefa da primeira fase>"` (correspondência exata do nome da tarefa)
   - Opcionalmente `project` para reduzir o escopo
   - Template: varredura de portas, mapeamento de ativos, varredura de vulnerabilidades etc. (pode não incluir SubdomainScan)
   - Os subdomínios são distribuídos como alvos independentes para cada nó, com maior eficiência paralela

Também é possível, na página de ativos "Subdomínio" da interface Web, filtrar pelo nome da tarefa e usar "Criar tarefa a partir de subdomínios", com o mesmo efeito.

```mermaid
flowchart LR
  A[Lista de domínios raiz] --> B[Fase 1: general + SubdomainScan]
  B --> C[Subdomínios registrados no banco]
  C --> D[Fase 2: subdomain + task==nome da tarefa da Fase 1]
  D --> E[Módulos de portas/ativos/vulnerabilidades, etc.]```

### 3.4 Criar template de varredura

1. `list_plugin_modules` → lista de nomes de módulos
2. `list_plugins` (pode filtrar por `module`) → `hash` e `parameter` padrão de cada plugin
3. `create_scan_template`: use `modules` para especificar "módulo → array de hashes de plugins"

---

## 4. Consulta de ativos (`list_assets` / `count_assets`)

`count_assets` e `list_assets` usam os mesmos `asset_type`, `search`, `filter`, retornando `{ "total": N }`, correspondendo ao endpoint Web `/api/assets/common/total`.

```json
{
  "asset_type": "subdomain",
  "search": "task==\"nome de alguma tarefa\"",
  "filter": {"project": ["<ObjectID do projeto>"]}
}
```

**Recomendações de desempenho (válidas para `list_assets` / `count_assets`):** quando houver condição de projeto, use preferencialmente `filter.project` para reduzir o escopo; em `search`, para campos já indexados, use `==` (igualdade exata) ou `^` (correspondência de prefixo) sempre que possível (ver [4.3](#43-search-expressão-de-busca)), evitando consultas difusas `=` em grande escala que tornam a resposta lenta. Sem contexto de projeto, não é obrigatório adicionar filtro de projeto.

Os tipos que suportam `filter.project` estão na tabela de [4.4](#44-filter-filtragem-exata).

### 4.1 Tipo de ativo `asset_type`

`asset`, `RootDomain`, `subdomain`, `app`, `mp`, `UrlScan`, `SensitiveResult`, `DirScanResult`, `crawler`, `vulnerability`, `PageMonitoring`, `IPAsset`, `SubdomainTakerResult`

Exemplos de aliases: `web`→asset, `vuln`→vulnerability, `ip`→IPAsset, `url`→UrlScan

### 4.2 Descrição dos parâmetros


| Parâmetro                | Descrição                                          |
| ------------------------ | -------------------------------------------------- |
| `pageIndex` / `pageSize` | Paginação, padrão 1 / 20                           |
| `search`                 | Expressão de busca (ver próxima seção)             |
| `filter`                 | JSON de filtragem exata (ver próxima seção)        |
| `sort`                   | Apenas UrlScan e DirScanResult suportam ordenar por `length` |
| `sid`                    | Apenas SensitiveResult: nome da regra sensível     |


`search` e `filter` **podem ser usados simultaneamente**.

### 4.3 search — expressão de busca

DSL personalizada (**não é SQL**):


| Operador | Significado | Índice | Exemplo                          |
| ---- | ---- | ---- | --------------------------- |
| `=`  | Correspondência difusa (regex) | Não usa índice | `domain=example`            |
| `==` | Correspondência exata (igualdade) | **Usa índice** | `port==443`                 |
| `!=` | Exclusão   | — | `port!="80"`                |
| `&&` | E    | — | `domain==example.com && port==443` |
| `||` | Ou    | — | `title=admin || body=login` |


**Índices e operadores:** campos como `domain`, `ip`, `port`, `title` já possuem índice, mas apenas **`==` (igualdade exata)** ou **correspondência de prefixo com valor iniciado por `^`** (ex.: `domain=^example.com`) usam o índice; **`=` é convertido em correspondência difusa regex e não usa o índice**, podendo ficar lento com grande volume de dados.

**Campos de search comuns a todos os tipos:** `tag`, `task` (nome da tarefa), `rootDomain`

**project não pode ser escrito no search** (inválido ou gera erro quando combinado com `&&`). Para filtrar por projeto, use `filter.project`.

**Campos de search comuns por tipo:**


| asset_type           | Campos                                                                                  |
| -------------------- | ----------------------------------------------------------------------------------- |
| asset                | domain, ip, port, service, app, title, statuscode, icon, banner, type, body, header |
| RootDomain           | domain, icp, company                                                                |
| subdomain            | domain, ip, type, value                                                             |
| app                  | name, icp, company, category, description, url, apk                                 |
| mp                   | name, icp, company, category, description, url                                      |
| UrlScan              | url, input, source, resultId, type                                                  |
| SensitiveResult      | url, sname, body, info, md5                                                         |
| DirScanResult        | url, statuscode, redirect, length                                                   |
| vulnerability        | url, vulname, matched, request, response, level                                     |
| crawler              | url, method, body, resultId                                                         |
| PageMonitoring       | url, hash, diff, response                                                           |
| IPAsset              | ip, domain, port, service, webServer, app                                           |
| SubdomainTakerResult | domain, value, type, response                                                       |


**Exemplos de search:**

- `domain==www.example.com && port==443` (igualdade exata, usa índice)
- `domain=^example.com` (correspondência de prefixo, usa índice)
- `ip==192.168.1.1`
- `task=="nome de alguma tarefa"`
- `level==high` (vulnerability)
- `statuscode==200` (DirScanResult)

Use `=` apenas quando precisar de correspondência difusa (contém), ex.: `title=admin` (não usa índice; conveniente combinar com condições como projeto para reduzir o escopo).

### 4.4 filter — filtragem exata

Objeto JSON: múltiplos valores para a mesma key são **OR**, keys diferentes são **AND**.

**Quando houver condição de projeto, use preferencialmente `project`:** se o usuário ou o contexto já definir o projeto e o asset_type suportar `project`, inclua-o para reduzir o escopo; sem informação de projeto, não é obrigatório.


| filter key   | Significado       | Descrição do valor                                                     |
| ------------ | -------- | -------------------------------------------------------- |
| `project`    | Projeto ao qual pertence     | **ObjectID**, obtido com `list_projects` / `list_projects_data` |
| `task`       | Tarefa de origem     | **Nome da tarefa**, use o `name` de `list_tasks`                         |
| `port`       | Porta       | Ex.: `"443"`                                                |
| `service`    | Serviço/protocolo    | Ex.: `"https"`                                              |
| `app`        | Fingerprint de aplicação     | Ex.: `"Nginx"`                                              |
| `icon`       | Hash do ícone  |                                                          |
| `statuscode` | Código de status HTTP | Principalmente para asset                                               |
| `status`     | Status       | Código HTTP de UrlScan/DirScan; status de tratamento de vulnerabilidade/informação sensível                       |
| `level`      | Nível de vulnerabilidade     | critical / high / medium / low / info                    |
| `type`       | Tipo       | Ex.: tipo de registro de subdomínio A, CNAME                                         |
| `color`      | Cor da regra sensível   | SensitiveResult                                          |
| `sname`      | Nome da regra sensível    | SensitiveResult                                          |
| `tags`       | Tags       |                                                          |


**filter keys disponíveis por tipo:**


| asset_type                            | filter key                                                      |
| ------------------------------------- | --------------------------------------------------------------- |
| asset                                 | project, port, service, app, icon, statuscode, type, task, tags |
| RootDomain                            | project, tags                                                   |
| subdomain                             | project, type, task, tags                                       |
| app / mp                              | project, tags                                                   |
| UrlScan                               | status, tags                                                    |
| DirScanResult                         | status, tags                                                    |
| SensitiveResult                       | status, color, sname, tags                                      |
| crawler                               | project, task, tags                                             |
| vulnerability                         | project, level, status, task, tags                              |
| PageMonitoring / SubdomainTakerResult | tags                                                            |
| IPAsset                               | project, port, service, app                                     |


**Exemplo de filter:**

```json
{"project": ["<ObjectID do projeto>"], "port": ["443"]}
```

**Exemplo de consulta combinada:**

```json
{
  "asset_type": "asset",
  "search": "domain=^baidu && port==443",
  "filter": {"project": ["<ObjectID do projeto>"]},
  "pageIndex": 1,
  "pageSize": 10
}
```

**Atenção:**

- Quando houver condição de projeto, inclua preferencialmente `filter.project` (quando suportado); sem contexto de projeto, não é obrigatório
- Não preencha `filter.project` com o nome de exibição do projeto
- Use `==` para valores conhecidos e `^` para prefixo; evite abusar de `=` (correspondência difusa) em tabelas grandes
- Para o status HTTP de UrlScan use `filter.status`; para DirScanResult pode-se usar `statuscode==200` no search
- Para SensitiveResult por nome de regra: use `sname=nome_da_regra` no `search`, ou `filter.sname`

### 4.5 Ordenação sort

Apenas **UrlScan** e **DirScanResult** suportam:

```json
{"length": "ascending"}
```

Outros tipos ignoram `sort` e ordenam por tempo por padrão.

---

## 5. Nomes dos módulos de template de varredura

`TargetHandler`, `SubdomainScan`, `SubdomainSecurity`, `PortScanPreparation`, `PortScan`, `PortFingerprint`, `AssetMapping`, `AssetHandle`, `URLScan`, `WebCrawler`, `URLSecurity`, `DirScan`, `VulnerabilityScan`, `PassiveScan`

---

## 6. Solução de problemas


| Sintoma        | Tratamento                                                 |
| --------- | -------------------------------------------------- |
| MCP sem ferramentas   | Verifique URL, API Key e se o ScopeSentry está em execução                    |
| 401 / 403 | Recrie ou troque a API Key                                    |
| Ativos não encontrados     | Confirme que `filter.project` é um ObjectID; não escreva project no search |
| Falha ao criar template/tarefa | `template` deve ser o ObjectID do template; `node` deve conter nomes de nós online            |
| Consulta lenta/travada   | Com projeto, adicione `filter.project`; no search, para campos indexados use `==` ou prefixo `^`, evite `=`; reduza `pageSize` |


---