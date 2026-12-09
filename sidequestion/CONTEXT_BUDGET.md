# Conversas laterais longas e orçamento de contexto

Corrigido em 2026-09-11. A implementação original tratava diretamente a contagem de caracteres do JSON da requisição como tokens e herdava a reserva de saída de 32K da tarefa principal; por isso, quando havia muito HTML, JS e resultados de ferramentas, perguntas laterais normais eram rejeitadas antecipadamente.

## Verificação de implementações open source

- [Contexto lateral do Grok CLI](https://github.com/superagent-ai/grok-cli/blob/fb97af83f06dca873281d60168430f06c8de6324/src/agent/agent.ts#L739): extrai trechos das mensagens de usuário e assistente mais recentes, com orçamento de aproximadamente 2000 caracteres e no máximo 400 caracteres por item. Não mantém histórico contínuo de perguntas e respostas laterais nesse caminho.
- [Requisição independente do Grok CLI](https://github.com/superagent-ai/grok-cli/blob/fb97af83f06dca873281d60168430f06c8de6324/src/utils/side-question.ts): sinal de cancelamento independente; limite de saída de 2048 tokens quando o modelo suporta; não fornece ferramentas.
- [Compactação da sessão principal do Grok CLI](https://github.com/superagent-ai/grok-cli/blob/fb97af83f06dca873281d60168430f06c8de6324/src/agent/compaction.ts): estima tokens, preserva conteúdo recente, atualiza o novo conteúdo no resumo antigo e trata truncamento entre turnos.
- [Compactação de sessão do OpenCode](https://github.com/anomalyco/opencode/blob/b3f1a96c6dd7adeb28b36dd11add1998fc84d67b/packages/core/src/session/compaction.ts): estimativa da requisição completa, reserva de saída/buffer, conteúdo recente mais resumo contínuo, requisição de resumo sem ferramentas; essa implementação usa por padrão orçamento recente de 8000 e limite de saída do resumo de 4096 tokens.
- [Recuperação de overflow do OpenCode](https://github.com/anomalyco/opencode/blob/b3f1a96c6dd7adeb28b36dd11add1998fc84d67b/packages/core/src/session/runner/llm.ts): só tenta recuperação de overflow quando a saída do assistente ainda não começou; a chamada recuperada não entra novamente no mesmo caminho de recuperação de overflow.

O ARTEX adota a abordagem de orçamento de saída independente, conteúdo recente com resumo contínuo e recuperação limitada. Mantém as mensagens estruturadas e o pareamento de ferramentas do norma v0.3.6, sem copiar a extração de texto do Grok; não grava os eventos de compactação da sessão principal do OpenCode no transcript principal do ARTEX.

## Orçamento e execução da requisição

- As mensagens seguem a estimativa do norma por bytes UTF-8 dos blocos de conteúdo e a margem de 4/3; também são contabilizados o prompt de sistema, o schema das ferramentas e a sobrecarga de encapsulamento das mensagens. A estimativa não é uma contagem exata de tokens do modelo.
- A saída lateral tem por padrão no máximo 8192 tokens e não excede o limite de saída já definido na configuração principal. A variável de ambiente do serviço `ARTEX_BTW_MAX_OUTPUT_TOKENS` permite definir um limite entre 256 e 32768; não altera o modelo padrão do produto nem os parâmetros da tarefa principal.
- O orçamento de entrada é a janela de contexto menos o limite de saída e a margem de segurança; janelas desconhecidas usam o padrão da plataforma de 200K. A margem de segurança é 5% da janela, com mínimo de 128 e máximo de 8192 tokens.
- Perguntas e respostas bem-sucedidas são carregadas em lotes de no máximo 20 grupos, em ordem crescente de número de sequência. No máximo 20 grupos de texto original são mantidos, com orçamento de tokens de no máximo 1/4 do orçamento de entrada e não superior a 16K.
- Perguntas e respostas excedentes são atualizadas no resumo contínuo. O resumo inclui a origem histórica e o horário de contexto; respostas antigas do assistente não equivalem a novas evidências de ferramentas e, em caso de conflito, prevalece o snapshot principal mais recente.
- Se o contexto principal ainda for longo demais, apenas as mensagens antigas da cópia do resumo são resumidas, mantendo no máximo 8K tokens recentes; o ponto de corte não separa chamadas de ferramentas de seus resultados. Um único grupo grande demais entra inteiro no resumo.
- A entrada do resumo é dividida em blocos seguros em UTF-8 conforme a janela restante real, com limite inicial de saída de 2048 tokens. Se o resumo vier vazio, truncado ou longo demais, o material original é usado para uma nova tentativa automática: o orçamento de saída sobe para 8192 tokens e exige-se que o corpo seja reduzido para no máximo 600 tokens. O particionamento reserva antecipadamente o espaço de saída e de prompt necessário para a nova tentativa; um resumo parcial com falha não é usado como entrada da próxima tentativa. Chamadas de ferramentas e erros do Provider falham diretamente, e nenhum resumo inválido é gravado no cache. Uma única execução lateral faz no máximo 12 chamadas de resumo (incluindo novas tentativas) e está sujeita ao mesmo timeout de 120 segundos; ao atingir o limite, falha explicitamente, sem loop infinito.
- Se o modelo retornar pela primeira vez um erro de contexto excedido e ainda não tiver emitido texto ou chamadas de ferramentas, reduz-se mais e tenta-se novamente no máximo uma vez; se o tamanho estimado não diminuir, a recuperação é interrompida imediatamente. Outros erros do modelo e saídas parciais em streaming não acionam essa recuperação.
- Todo uso já obtido, incluindo resumos, tentativas com falha e uso no cancelamento, é acumulado na mesma requisição lateral. Quando o Provider não retorna uso, ainda só é possível registrar zero; a estimativa não pode ser apresentada como uso real.

## Persistência e interface

`side_question_sessions.memory` armazena o resumo de perguntas e respostas antigas, os ordinals cobertos e o resumo do contexto principal em cache por identidade de snapshot. `side_question_requests.context_info` armazena a fase de preparação, o número real de grupos reproduzidos, o uso de resumos e as estimativas de orçamento.

O resumo só é salvo se a requisição original ainda estiver em execução e a versão de limpeza corresponder; a limpeza também apaga o cache, e gravações atrasadas não restauram dados já limpos. Um novo snapshot não reutiliza o resumo do snapshot antigo. Os campos de resumo são salvos junto com o arquivamento de tarefas v3; ao restaurar um v3 antigo sem os novos campos, preenche-se um objeto vazio, e v1/v2 continuam compatíveis.

O POST primeiro aceita e retorna a requisição; a preparação e a compactação são executadas em segundo plano, sem manter o lock de admissão ou transação de banco de dados. O SSE/histórico exibe as fases de preparação, organização de perguntas e respostas, compactação da cópia e resposta; uma falha de compactação é salva como estado terminal de falha dessa requisição lateral. O frontend mantém o erro e restaura o rascunho da pergunta que falhou nesta execução, sem usar notificações flutuantes que cubram a caixa de entrada; o polling do histórico não apaga mais o erro de envio.

## Investigação de falhas de resumo em 2026-11-11

A mensagem original "O resumo lateral não foi gerado completamente, tente novamente" agrupava três causas diferentes: corpo vazio, truncamento por `max_tokens` / `length` e chamadas de ferramentas; a falha de qualquer bloco de resumo impedia a resposta formal. A primeira pergunta também acionava o resumo ao encontrar um snapshot principal longo demais, não apenas quando o histórico lateral ultrapassava 20 grupos. Com 2048 tokens fixos e sem recuperação de resumo, uma nova tentativa manual do usuário ainda podia percorrer o mesmo caminho de falha.

`Thinking=disabled` é uma intenção da requisição e não garante que todos os endpoints compatíveis parem o raciocínio. Por exemplo, o adaptador atual de Chat Completions do norma v0.4.3 ainda repassa o `reasoning_effort` do profile; o raciocínio pode consumir o orçamento de saída. O aumento do orçamento de recuperação serve para acomodar esse caso, e o corpo do resumo ainda deve respeitar o limite original de estimativa de 2200 tokens. O erro final agora distingue truncamento de saída (incluindo orçamento e motivo de parada), ausência de corpo, chamadas de ferramentas e resumo longo demais.

O acima é o mecanismo de falha confirmado pelos caminhos de código e pela regressão com Provider simulado. O banco de testes local não tem requisições laterais nem registros de chamadas de modelo correspondentes, portanto não é possível determinar a qual categoria específica pertence o caso do usuário em campo nem quantificar a frequência.

Verificação desta alteração: `go test -race ./sidequestion -count=1` e a build do backend passaram; os novos casos cobrem corpo vazio, apenas raciocínio, os dois motivos de truncamento, recuperação de resumo longo demais, além de múltiplos blocos UTF-8, janelas de 32K/200K, cancelamento, limite compartilhado de chamadas, uso em falhas e integridade do cache. Em PostgreSQL isolado, os testes de db/server/agent relacionados a perguntas laterais e arquivamento passaram: 33 testes e subtestes, sem skips. `TestSideTaskArchiveVersions` (incluindo três subtestes) e `TestSideTaskContextModelUnavailableIsDistinct` falharam; ao reexecutar com o código de resumo e os testes do commit inicial `5860bf8` via overlay do Go, os itens com falha e a contagem de aprovações foram os mesmos, tratando-se de um problema de baseline já existente. Nesta alteração não foram chamados modelos reais nem serviços implantados.

## Registro de verificação

- Reprodução de 19/20/21/50 grupos, preservação de conclusões antigas entre 20 grupos, reutilização do cache de resumo após reinício: aprovado automaticamente.
- Respostas longas em chinês e contexto de código, orçamento de requisição particionada, pareamento de ferramentas, snapshot inalterado, invalidação do cache em novo snapshot: aprovado automaticamente.
- Falha/cancelamento/truncamento/resumo longo demais/retorno de ferramentas no resumo, corrida de limpeza, limite de chamadas, apenas uma recuperação de overflow e não repetição em fluxo parcial: aprovado automaticamente.
- Em PostgreSQL independente: paginação, reinício, arquivamento v1/v2/v3, restauração de cache de resumo e metadados de orçamento, v3 antigo sem os novos campos, 20 sessões pai compartilhando quatro vagas concorrentes: aprovado.
- Build do serviço candidato em Go, verificação TypeScript do frontend, verificação Biome dos componentes alterados e build de produção Next.js em diretório independente: aprovado.
- O navegador integrado, usando um fixture de UI independente, validou em 1280×720 e 390×844 as fases de organização, o aviso de escopo do resumo, a restauração do rascunho após falha, a ausência de notificações flutuantes de erro, a ausência de overflow horizontal e a ausência de erros no console. O fixture temporário foi removido.
- Reprodução somente leitura do snapshot existente do Worker local: a nova verificação de orçamento passou; por exemplo, o snapshot de 293085 caracteres do Worker #3 não é mais rejeitado erroneamente pela contagem local de caracteres. Este item não envolveu chamadas a modelos externos.
- O teste de conversa real que enviaria o snapshot privado do Worker ao Grok foi recusado pela revisão de aprovação automática nesta alteração, não foi executado e não conta como aprovado.
- Em 2026-09-11 00:37, o backend local foi reiniciado conforme solicitado pelo usuário, mantendo o banco de dados, o diretório de dados e a configuração de login originais. O SHA-256 do arquivo em execução coincide com o do binário candidato; o `/api/health` do backend e do proxy do frontend retornaram normal.

Comandos de verificação (usando apenas banco de testes independente):

```sh
go test -race ./sidequestion ./db ./server -run 'TestSide|TestCheckpoint|TestSnapshot|TestBuildRequest|TestService|TestMainSide|TestTaskArchive' -count=1
go build ./cmd/artex
npx tsc --noEmit
npm run build -- --webpack
```

A build de produção do frontend usa uma cópia independente para evitar sobrescrever o `.next` da pré-visualização atual. O serviço candidato está em `/private/tmp/artex-btw-budget-candidate`, foi copiado para `/private/tmp/artex-btw-preview/artex` e iniciado; o backup do binário original é `artex.before-context-budget` no mesmo diretório.