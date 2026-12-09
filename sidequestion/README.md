# ARTEX `/btw`

O chat comum, o MainAgent de tarefas e o Worker da própria tarefa atual suportam perguntas laterais independentes. Basta digitar `/btw pergunta` na caixa de entrada principal para enviar; um `/btw` vazio ou o botão "pergunta lateral" abre o histórico. No desktop, usa-se uma barra lateral com largura ajustável; no mobile, um Drawer.

As respostas laterais são geradas a partir do snapshot de contexto do Agent no momento do envio, com suporte a exibição em streaming, perguntas de acompanhamento, parada e limpeza. Fechar o painel, atualizar a página ou desconectar o SSE não cancela a requisição ao modelo. Parar afeta apenas a lateral atual; limpar cancela a lateral e exclui o histórico lateral, preservando o snapshot do contexto principal.

## Limites de implementação

Mantém-se o uso de Go, norma v0.3.7, Next.js e os componentes existentes de Markdown / ResizablePanel / Drawer / AlertDialog; não se modificou o código-fonte do norma nem se adicionaram dependências para a lateral. Planner, Workers herdados de outras tarefas e a promoção de subtarefas do tipo ferramenta não fazem parte deste escopo.

```mermaid
flowchart LR
    A[QueryDeps do Agente Principal] --> B[Vinculação real do Provider]
    B --> C[Snapshot estruturado imutável]
    B --> D[Ciclo normal de ferramentas do Agente Principal]
    C --> E[(Snapshot mais recente no PostgreSQL)]
    E --> F[Snapshot + última pergunta-resposta bem-sucedida do canal lateral + pergunta]
    F --> G[Solicitação única ao Provider pelo SideQuestionService]
    G --> H[(Histórico e uso independentes do canal lateral)]
    H --> I[Resposta acumulada SSE / painel do canal lateral]```

- `capture.go` marca apenas as requisições do loop principal em `Options.Deps.CallModel / CallModelSync`. O decorator do Provider fica dentro do modelo concreto, após a seleção externa do pool de roteamento, registrando assim o modelo efetivamente selecionado; requisições de compactação e resumo não sobrescrevem o snapshot.
- O snapshot é publicado no início da requisição, na resposta completa do modelo e no estado terminal da execução. Respostas parciais em geração não são publicadas; as chamadas de ferramenta mantêm o pareamento via `MessagesForAPI` do norma, e os resultados de ferramentas entram no snapshot na próxima requisição ao modelo principal ou no estado terminal da execução. A interrupção do streaming preserva o último limite válido.
- O snapshot preserva mensagens estruturadas, prompt de sistema, definições de ferramentas e parâmetros de geração por meio de deep copy em JSON. A inferência do modelo não mantém o lock do snapshot nem transação de banco de dados.
- O `SideQuestionService` chama o Provider concreto; quando necessário, gera primeiro um resumo lateral, e a resposta final só permite uma nova tentativa após redução caso o contexto exceda o limite pela primeira vez e ainda não tenha sido emitido texto/chamada de ferramenta. Não cria agent session, não se conecta ao executor de ferramentas, ao transcript principal, ao fluxo de atividades ou ao grafo de tarefas, nem passa pela cadeia de troca de modelo da tarefa. A resposta mantém as definições de ferramentas para compatibilidade com o contexto estruturado de ferramentas existente; requisições de resumo não fornecem ferramentas. Chamadas de ferramenta recém-retornadas não têm caminho de execução.
- Uma requisição em execução por sessão pai, no máximo quatro por processo de serviço, com timeout único de 120 segundos. A lateral usa um contexto de cancelamento independente sob o ciclo de vida do serviço.
- As requisições laterais preservam a referência à configuração do modelo e um resumo de identidade não sensível; as credenciais são obtidas da configuração existente no momento da requisição. Se a configuração for excluída, ou se campos de identidade como modelo, protocolo ou endereço mudarem, é necessário executar primeiro o Agent principal para atualizar o snapshot. Os testes não alteram o modelo padrão do produto.

## Persistência e recuperação

`db/schema.sql` cria automaticamente `side_question_sessions` e `side_question_requests`. A primeira armazena o recurso pai, o snapshot mais recente, o número de execução, a versão e a versão de limpeza; a segunda armazena a pergunta, a resposta acumulada, o status, o modelo, o horário do snapshot, o uso, o número de sequência de eventos e o número de sequência de paginação.

A chave da sessão pai usa o conversation ID, ou task ID + exploration ID + intent ID. O Worker não usa nomenclatura de slot de execução reutilizável.

O snapshot é gravado por merge por sessão pai, atualizado a cada 250 ms, e o banco compara `(run_id, version)` para evitar que versões antigas sobrescrevam. O snapshot selecionado é salvo novamente antes do envio da lateral. Após gravação bem-sucedida, o snapshot grande em memória é liberado; em caso de falha, a versão pendente é mantida. O conteúdo acumulado da resposta é gravado no máximo a cada 250 ms à medida que chegam eventos de streaming, e o estado terminal é salvo imediatamente com retentativas limitadas em caso de erro de banco de dados.

Na inicialização do serviço, requisições `running` remanescentes são marcadas como `interrupted`, preservando a resposta parcial e o uso já gravados, sem reproduzir automaticamente a requisição. O contexto salvo com sucesso mais recente pode ser usado diretamente na próxima pergunta. Se a sessão principal da tarefa não tiver snapshot do Agent principal, será usado um contexto de tarefa somente leitura quando a tarefa já tiver descrição, resultados de Planner/Worker ou registros de descoberta; a cada GET/POST, um snapshot sintético com `RunID=0, Version=0` é reconstruído a partir dos materiais atuais da tarefa e do modelo atual. Linhas `(0,0)` legadas no banco de dados são usadas apenas para inicialização da sessão lateral, não são retornadas como contexto final e não entram em `side.latest/seen`; checkpoints reais subsequentes (`RunID>0`) sempre têm prioridade. As laterais de sessão, Worker e aprovação ainda exigem seus respectivos snapshots de Agent ou materiais de aprovação; somente quando realmente não houver material disponível é que se indica o modo de preparação correspondente.

A operação de limpeza incrementa a versão de limpeza e exclui as requisições; atualizações condicionais impedem que callbacks atrasados gravem novamente. A exclusão física do recurso pai depende de cascade por chave estrangeira; a exclusão lógica do Worker remove os dados laterais na mesma transação e rejeita snapshots atrasados subsequentes. O arquivamento de tarefas primeiro bloqueia novas requisições, aguarda a parada do fluxo principal, cancela e aguarda a gravação da lateral; o formato de arquivamento é v3, compatível também com v1/v2 sem tabelas laterais.

O histórico é preservado integralmente, retornando no máximo 20 itens por página por cursor de número de sequência. As requisições ao modelo reproduzem no máximo os 20 pares de pergunta-resposta bem-sucedidos mais recentes em texto original, limitando também o volume de reprodução por orçamento de tokens; pares mais antigos mantêm um resumo contínuo independente. Quando o contexto principal excede o orçamento, apenas as partes antigas da cópia lateral são resumidas, preservando as chamadas e resultados de ferramentas estruturados recentes. Resumo, progresso de preparação e uso entram juntos nos limites de concorrência, cancelamento e timeout de 120 segundos da lateral. Veja detalhes em [Orçamento de contexto e referências open source](CONTEXT_BUDGET.md).

## Contrato HTTP

Os caminhos a seguir são usados como `{parent}`, mantendo a autenticação e validação de recursos existentes:

- `/api/conversations/{id}`
- `/api/tasks/{id}/chat`
- `/api/tasks/{id}/intents/{iid}`

| Requisição | Retorno e comportamento |
| --- | --- |
| `GET {parent}/side-questions?before={ordinal}` | `items` ordenados do mais novo para o mais antigo, estado de execução `current` independente, metainformações de `snapshot`, `next_cursor`; cursor 0 indica página mais recente / sem próxima página |
| `POST {parent}/side-questions` | JSON `{ "question": "…", "client_request_id": "UUID" }`; nova requisição retorna 202 e o objeto da requisição; mesmo ID e pergunta retornam o objeto existente com 200 |
| `DELETE {parent}/side-questions` | Cancela e limpa as perguntas laterais da sessão pai atual |
| `GET /api/side-questions/{requestID}/events` | Evento SSE `snapshot`, `id` como número de sequência incremental, `data` como objeto completo de requisição acumulada; ao limpar, envia `cleared` |
| `POST /api/side-questions/{requestID}/cancel` | Cancelamento explícito; o estado terminal pode ser lido do histórico ou do SSE |

Limite de 4000 caracteres por pergunta. Sem snapshot, mudança na configuração do modelo, sessão pai ocupada ou conflito de ID idempotente retornam 409; limite global de concorrência retorna 429. Cada conexão SSE envia primeiro o estado acumulado, sem depender de fragmentos de texto recebidos anteriormente pelo cliente. O frontend faz merge por request ID + número de sequência e descarta callbacks antigos ao trocar de sessão pai ou limpar.

## Validação e referências

Verificações automatizadas, uso real de modelos e limitações conhecidas em [VALIDATION.md](VALIDATION.md).

Referência de requisição independente: [Grok CLI side-question.ts (commit fixo)](https://github.com/superagent-ai/grok-cli/blob/fb97af83f06dca873281d60168430f06c8de6324/src/utils/side-question.ts); referência de isolamento de execução: [OpenCode (commit fixo)](https://github.com/anomalyco/opencode/tree/b3f1a96c6dd7adeb28b36dd11add1998fc84d67b). O contexto do ARTEX usa as mensagens estruturadas do norma, sem adotar a abordagem de concatenar texto a partir de logs do frontend.