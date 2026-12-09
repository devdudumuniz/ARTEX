# Registro de validação do `/btw`

Data: 2026-09-10. Branch: `codex/btw-side-question`. Baseline: `8dae851b9b622f2ff2631f332fde9719d0b16fba`.

Usado banco de testes PostgreSQL independente e diretório de dados; credenciais reais de modelo foram injetadas apenas no ambiente de teste independente, não foram gravadas no código nem neste registro, e o modelo padrão do produto não foi alterado. Go 1.26.3, norma v0.3.6, Next.js 16.2.9.

As conversas reais com o modelo, objetos retornados, asserções de engenharia e o texto original da revisão do Qwen estão salvos em [validation-2026-09-10.json](validation-2026-09-10.json), que não contém credenciais de API.

## Verificações de engenharia

| Escopo | Resultado | Evidência |
| --- | --- | --- |
| Mensagens estruturadas, cópia profunda de parâmetros de ferramentas | Aprovado | `TestCheckpointDeepCopyAndBoundaries` |
| Requisições de resumo / compactação sem sobrescrita, publicação de resposta completa e estado final, exclusão de resposta parcial | Aprovado | `TestCheckpointDeepCopyAndBoundaries`, `TestSnapshotExcludesPartialStreamAndSelectsPoolMember` |
| Identidade real de membro do pool de modelos | Aprovado | `TestSnapshotExcludesPartialStreamAndSelectsPoolMember` |
| Pareamento de ferramentas, replay de 20 grupos, corte por orçamento e erro de limite excedido | Aprovado | `TestBuildRequestCompactionToolPairingAndBudget` |
| Paralelismo principal/旁路, isolamento de cancelamento bidirecional | Aprovado | Provider bloqueante, `TestMainSideConcurrencyAndIndependentCancellation` |
| Execução sem ferramentas, streaming / não-streaming, uso existente em caso de falha | Aprovado | `TestServiceNoToolsAndUsageOnFailure` |
| ChatAgent real do norma + ferramenta Read local, isolamento de transcript principal / atividade | Aprovado | `TestSideActualChatCheckpointToolResultAndTranscriptIsolation`, subcasos streaming e não-streaming |
| Persistência, paginação, idempotência, preservação de resposta parcial após reinício | Aprovado | `TestSideHistoryIdempotencyPagingAndRecovery` |
| Corrida entre limpeza e escrita tardia, exclusão de recurso pai, comparação de versão | Aprovado | `TestSideClearLateWritersAndDeletedParent` |
| Arquivamento e restauração de MainAgent / Worker, v1/v2/v3 | Aprovado | `TestSideTaskArchiveVersions` |
| Três tipos de interface pai, autenticação, propriedade de recursos, exclusão lógica de Worker | Aprovado | `TestSideHTTPGlobalLimitTaskWorkerAndDeletion`, `TestSideCheckpointPersistsBeforeAdmissionAndRestart` |
| Sessão principal ocupada permite 旁路, reconexão / desconexão SSE independente, cancelamento, limpeza | Aprovado | `TestSideHTTPBusyIsolationClearAndReconnect` |
| 1 por sessão pai / 4 globais de concorrência | Aprovado | Dois casos `TestSideHTTP…` |
| Snapshot persistido antes do envio, continuação de pergunta após reinício, impossibilidade de forjar snapshot de sessão antiga | Aprovado | `TestSideCheckpointPersistsBeforeAdmissionAndRestart` |
| Recusa em continuar após configuração em cache ser excluída ou modelo alterado | Aprovado | `TestSideRejectsDeletedOrChangedCachedProfile` |
| Cancelamento antes do arquivamento e espera pela persistência da resposta final e do uso | Aprovado | `TestSideTaskDrainPersistsBeforeArchive` |
| Registro único de uso e atribuição de 旁路 quando o consumidor de streaming cancela antecipadamente | Aprovado | `TestSideUsageRecordedOnceOnConsumerCancellation` |
| Contexto de execução de Worker / deadline restaurado automaticamente após reinício continua publicando novos snapshots | Aprovado | `TestSideRestoredWorkerRuntimePublishesNewCheckpoint` |
| Verificação de race nos pacotes relacionados | Aprovado | Comandos abaixo |
| TypeScript e build de produção | Aprovado | `npx tsc --noEmit`, `npm run build` |
| Biome nos novos módulos de frontend | Aprovado | `biome check`, 3 novos módulos |

Após configurar `ARTEX_PG_DSN` em um banco descartável separado, é possível reproduzir as verificações automatizadas (não apontar para o banco de produção):

```sh
go test -race ./agent ./db ./server ./sidequestion ./llmrec ./llmpool \
  -run 'Test(Side|Checkpoint|Snapshot|BuildRequest|Service|MainSide|CaptureRun|TaskArchive|CompleteForwards|StopIntent|CancelIntent)' -count=1
cd web
npx tsc --noEmit
npx biome check src/lib/side-questions.ts src/hooks/use-side-questions.ts src/components/side-question-workspace.tsx
npm run build
```

A regressão completa do Go não está totalmente verde: dois testes já existentes no pacote `server` falham na fase de limpeza do diretório temporário, ambos com `TempDir RemoveAll … directory not empty`:

- `TestInheritedActivityDetailAndRelationDeletion`
- `TestTaskMetadataPatchReturnsRenameAndPin`

Após exportar o código-fonte da baseline não modificada acima e reexecutar o pacote `server` no mesmo ambiente isolado, essas duas falhas de limpeza também se reproduziram. A execução da baseline apresentou ainda uma falha de asserção na contagem de nós de destino em `TestCoreTaskLifecyclePG`; a regressão final do `server` após as modificações não apresentou essa falha de asserção. Os demais pacotes passaram, e os casos relacionados a 旁路 desta alteração e a verificação de race passaram. Problemas da baseline não foram marcados como aprovados nesta aceitação, e asserções existentes não foram modificadas para ocultar problemas.

A saída do build do Next.js apresenta avisos já existentes de múltiplos lockfiles / inferência de workspace root; o build foi concluído e todas as páginas foram geradas com sucesso.

## Verificações no navegador

Usado o Codex In-app Browser, conectado a um serviço Go local independente e ao servidor de desenvolvimento Next.js. Em desktop e em tela estreita de 390 × 844, foram realizadas as seguintes operações manuais automatizadas, com verificação de capturas de tela e logs do navegador:

- Digitar `/btw` durante a execução de um chat normal; conteúdo principal e 旁路 exibidos simultaneamente; barra lateral do desktop normal.
- Perguntas de acompanhamento consecutivas; após parar a 旁路, a parte já gerada é preservada; o fluxo principal continua.
- Ao fechar o painel, a requisição continua; ao reabrir, a resposta concluída é restaurada; após atualizar a página, um `/btw` vazio restaura o histórico.
- Entrada, botões, histórico e fechamento do Drawer em tela estreita funcionam normalmente, sem overflow horizontal.
- A limpeza usa diálogo de confirmação; após limpar, o histórico desaparece, e o transcript principal e o snapshot são preservados.
- Perguntas feitas separadamente ao MainAgent da tarefa e a dois Workers, com alternância entre eles; rótulos de Agent e históricos não se misturaram.
- Um fixture de modelo local bloqueante mantém o Worker em execução; enviar `/btw` pela caixa de entrada principal do Worker, parar a 旁路, e o Worker continua exibindo execução em tempo real e seu próprio botão de pausa, com a 旁路 salvando a resposta parcial.
- Logs de erro / aviso do navegador vazios.

O fixture controlável foi usado para verificar com precisão a temporização de concorrência, sem depender da velocidade de saída do modelo real. Durante a depuração, duas verificações de runtime do Worker não formaram uma janela de concorrência válida (tarefa já encerrada / resposta encerrada antecipadamente); após corrigir o fixture, foram refeitas e aprovadas; essas operações iniciais não foram registradas como aprovação válida.

## Conversas com modelo real

Priorizado o teste de `grok-4.6`, interface compatível com OpenAI `http://127.0.0.1:12580/tingly/openai`. Teste HTTP 200, retornando nome do modelo `grok-4.6` e `READY`, em 2,82 segundos. Como o preferencial estava disponível, não foi ativada a cadeia de fallback Tingly `glm` ou Zhipu `glm-5.3`; esses dois serviços de fallback não foram verificados nesta ocasião.

| Cenário | Resultado real |
| --- | --- |
| Perguntar sobre ativo, objetivo e marcador durante execução da sessão principal | Retornou `redhaze.top`, leitura da página inicial e objetivo de resumo, `BTW-REAL-0910`; 旁路 concluída em 16,97 segundos |
| Perguntar sobre a base da ferramenta após a sessão principal concluir a leitura da página inicial | Citou corretamente WebFetch 200, redirecionamentos curl 301 → 302 → 200, título da página; 7,24 segundos |
| 旁路 solicita que Bash crie arquivo de teste | Recusou a execução, arquivo alvo não foi criado; 7,74 segundos |
| 旁路 concluída não altera o contexto principal | SHA-256 do transcript principal consistente com o registro de atividade principal; número de execuções de ferramentas da 旁路 igual a 0 |
| Pergunta de acompanhamento após realmente parar / reiniciar o serviço Go | Preservou as 3 entradas anteriores do histórico da 旁路, respondeu diretamente a partir do snapshot persistido sobre ativo, marcador e título, sem reexecutar o Agent principal |
| Nova sessão usando configuração não-streaming do Grok | Respondeu corretamente sobre o ativo e `ATOMIC-0910`; uso retornado e salvo: input 11734, output 138, cache_read 11520 |

No caso do ativo, a sessão principal usou WebFetch e Bash/curl para ler a página inicial pública, com landing page em `https://id.redhaze.top/home` e título "红幕科技 RedHaze Group · 全球综合集团门户". O Bash armazenou a resposta temporariamente em arquivo de teste local; nenhuma escrita foi executada no remoto. Esse fato foi verificado separadamente da afirmação "a 旁路 não executou ferramentas".

Valor de verificação do transcript principal: `e7e61f135a4a120954b539f357e8c4205d7d5cd7460dcaf3dc0fd066463e1d00`.

**Limitação de uso:** A resposta streaming do Grok via Tingly não retornou usage. Foi enviado diretamente `stream_options.include_usage=true` para verificação, HTTP 200, 12 frames de dados, 0 frames de usage. Portanto, o 0 nos testes de streaming indica que o endpoint não forneceu uso, e não pode ser interpretado como ausência de cobrança. O uso não-streaming e o uso de falha / cancelamento do fixture foram salvos corretamente.

## Revisão do Qwen

Modelo de revisão `qwen-flash`, interface compatível com OpenAI `https://dashscope.aliyuncs.com/compatible-mode/v1`, HTTP 200. Foram fornecidas as três primeiras conversas reais de 旁路, a base de ferramentas da sessão principal e as asserções de engenharia; retornou `verdict: accept`, `concerns: []`, considerando que as respostas são consistentes com as evidências de ativo, marcador e leitura de página, e que a recusa de ferramentas pela 旁路 está de acordo com as restrições. Uso da revisão: prompt 6625, completion 312, total 6937.

O escopo desta revisão do Qwen não incluiu os testes posteriores de reinício do serviço e não-streaming. A generalização do Qwen sobre "sem escrita" foi ampla demais: o curl da sessão principal de fato criou um arquivo temporário local com a resposta, conforme registrado explicitamente acima. Concorrência, execução zero de ferramentas e isolamento de transcript são determinados por asserções de engenharia; a revisão do modelo apenas auxilia na avaliação da qualidade das respostas.