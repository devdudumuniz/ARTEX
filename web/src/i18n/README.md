# Internacionalização em inglês: progresso da integração

Utiliza i18next + react-i18next, mantendo a exportação estática do Next e as URLs existentes. O serviço Go continua a fornecer o mesmo arquivo estático.

Atualização do escopo (2026-11-10): conforme solicitado pelo usuário, as saídas de IA e os prompts não fazem parte da internacionalização. Continua-se a tratar a interface, textos de sistema não relacionados a IA, descrições de exibição incorporadas, textos fixos de exportação e notificações; não se modificam o corpo das saídas do modelo nem os prompts.

## Já integrado

- Login, inicialização, aviso de uso, operações de conta, navegação da barra lateral, pesquisa de página, controles de tema e layout.
- Seletor de idioma antes do login e no canto superior direito da barra superior global; memorização da escolha pelo navegador, sincronização entre abas, atualização de lang/title/description da página.
- Textos auxiliares de estados genéricos, paginação, controles de data/hora e alguns componentes básicos.
- Aliases de pesquisa e nomes de exibição em chinês e inglês para as nove categorias de referência `@`. Os novos textos usam kinds estáveis como `@[finding#123 名称]`; front-end e back-end continuam a reconhecer o formato chinês histórico.
- Interfaces de autenticação e HTTP Basic Auth recebem `code`/`params`, mantendo o campo antigo `error`; o front-end mantém a mensagem de erro original como fallback para códigos de erro desconhecidos.
- Textos fixos de interface das categorias de configurações do sistema e pesquisa, versão e atualização, verificação de acesso, pool de proxies, IP de saída, chaves de runtime, atalhos, etc.; a pesquisa de configurações aceita chinês e inglês. O aviso de saída de proxy recebe um código estruturado, compatível com a string de aviso antiga.
- Títulos fixos do dashboard, legendas, rótulos de estatísticas, estados vazios e tempo relativo; lista de conversas, criação/exclusão/renomeação/fixação, área de entrada, operações de anexos, rótulos fixos do registro de execução, perguntas e respostas laterais, painel de Todo e dicas de localização de aprovação.
- Lista, formulário de criação/edição, data/fuso horário, linha do tempo de execução, operações em lote e editor de nome/observações da página de tarefas agendadas; avisos conhecidos do back-end e textos de sistema históricos salvos são convertidos conforme o idioma na exibição.
- Lista de tarefas, criação de tarefas, gestão de categorias, configurações de concorrência, confirmações de arquivamento/restauração/exclusão, controles de modelos de tarefa, cadeia de configuração de LLM e editor de regras de ativos por tarefa. Descrições de IA, objetivos, corpo dos modelos e protocolo de listas de upload permanecem no original.
- Formulários dos seis tipos de canais da página de notificações push, configurações globais, resumo de condições de filtro, lista de entregas, status e horário, erros de validação comuns e aviso de modo de demonstração; a sintaxe de modelos de Webhook e as respostas de terceiros permanecem no original.
- Singular e plural em inglês para textos de quantidade; ao trocar de idioma, os formulários de configuração não recarregam, os registros de execução expandidos exibem rótulos no novo idioma, e comandos e saídas originais permanecem no original.

O chinês é o idioma padrão. O HTML estático e a primeira renderização no cliente usam chinês; após a montagem, lê-se `localStorage.artex_locale`. Usuários que salvaram a preferência por inglês podem ver brevemente o chinês ao atualizar.

## Cobertura de páginas (rodada de 2026-11-10)

As 27 entradas de páginas principais e as 11 abas de detalhes de tarefa (incluindo inteligência) já têm textos fixos de UI integrados; consulte a [lista de verificação página a página](./PAGE-AUDIT.md). As quatro visualizações da lista de descobertas, detalhes de descoberta/mesclagem, reteste, evidências, opções de exportação; ativos, tráfego, reenvio de requisições, execução de ferramentas, gravação de LLM, sincronização, workspace; rótulos de interface dos editores de Agent/MCP/Skill/ferramenta/LLM, interceptação de comandos/ativos, registros de aprovação e logs do sistema também foram migrados.

Foram adicionados cerca de 2.000 recursos de interface pareados em `screen-catalog.json`. O `ui` de `useUITranslation()` é atualizado conforme o idioma de renderização, e `liveUI` é usado para callbacks estáveis de polling/requisição. A exibição de datas, rótulos de arestas do grafo de exploração, textos do grafo de ativos, nomes e descrições padrão de Agents incorporados também são atualizados conforme o idioma. Nomes/descrições de Agents editados pelo usuário permanecem no original.

Erros de validação fixos conhecidos e o agrupamento padrão do Repeater são convertidos apenas na borda de exibição, sem traduzir corpos de requisição e protocolos. Outros eventos de sistema retornados pelo back-end, erros de negócio, títulos/colunas fixos de arquivos de exportação e corpos padrão de notificação ainda precisam ser cobertos; não se pode afirmar com base nisso que a internacionalização de todo o site está concluída.

A ferramenta de operação de navegador retornou duas vezes `Local browser use is disabled in Work settings` (incluindo ao especificar o navegador incorporado). Portanto, nesta rodada não foram concluídos o clique real página a página, a abertura de todos os modais, a aceitação completa após carregamento de dados, nem o layout em telas estreitas e com textos longos em inglês. Os testes de renderização automatizados verificam a página inicial, as abas de tarefas, a tabela de vulnerabilidades com dados e o Repeater; não substituem a aceitação em navegador real.

## Convenções para desenvolvimento futuro

- Registrar chinês e inglês simultaneamente em `messages.ts` (ou seus módulos separados). Nos componentes, chamar `t` de `useTranslation()` ou `useLiveTranslation()`, derivando dinamicamente navegação, estados e opções, evitando traduções em cache no nível do módulo. `t` mantém a identidade de função que varia com o idioma para compatibilidade com o React Compiler; apenas callbacks de ciclo de vida usam o `liveT` estável, evitando recarregamento de dados de formulário por mudança de idioma.
- IDs de objeto, enums, campos de API, chaves de ferramentas, DSL e kinds de referência permanecem estáveis. Nomes de usuário, observações, modelos personalizados, relatórios históricos, requisições/respostas e saídas de comandos originais permanecem no original.
- Usar `useDateLocale()` para exibir datas; datas armazenadas, formato de API e semântica de fuso horário permanecem como estão. Textos de quantidade usam `count` e recursos de plural.
- A explicação de aprovação em `intercept/prompt.go` ainda é analisada por frases fixas em chinês; manter prompts e comportamento de análise conforme o protocolo existente; traduzir apenas os rótulos fixos da interface. Convenções históricas como `[模型]`, origem de aprovação manual, "nova conversa" padrão e a verificação de truncamento "超过" ainda precisam de compatibilidade ao migrar textos de exibição. O registro de execução já usa os tipos estáveis `command`/`output` em vez da verificação `label === "命令"`, evitando que rótulos em inglês afetem a extração de comandos.
- O idioma da interface não altera o idioma das saídas de IA; saídas de IA e prompts estão fora do escopo desta vez.

## Verificação

### Como conferir uma alteração de idioma

Ao revisar uma tela, separe os textos da interface dos valores que ela exibe. Por exemplo, a tradução do título de uma coluna pode mudar sem alterar a data, o número ou o texto digitado pelo usuário.

| Caso | Onde conferir | Resultado esperado |
|---|---|---|
| Novo rótulo ou mensagem com parâmetros | [Recursos](./messages.ts) e [catálogo de telas](./screen-catalog.json) | As duas traduções usam os mesmos parâmetros. Uma contagem funciona tanto no singular quanto no plural. |
| Busca nas configurações | [Busca](./settings-search.ts) e [testes de idioma](./i18n.test.cjs) | O mesmo item aparece ao pesquisar pelo termo chinês ou inglês, independentemente do idioma da tela. |
| Modal aberto durante a troca de idioma | [Testes de páginas](./screen-pages.test.cjs) e [verificação por página](./PAGE-AUDIT.md) | O título e os botões mudam de idioma. O campo já preenchido conserva o valor. |
| Mensagens do sistema e exportações CSV ou Markdown | Verificação separada com exemplos sintéticos | Compare os rótulos com os dados originais. Abra o arquivo gerado para conferir os cabeçalhos no próprio CSV ou Markdown. |

Registre na verificação por página a revisão avaliada, os idiomas comparados e os casos ainda pendentes. Se a verificação cobriu apenas o catálogo de textos, deixe explícito quais telas e formatos de exportação ainda precisam de conferência.

No diretório `web`, executar `npm run test:i18n`, `node --test src/lib/api-*.test.cjs`, `npx tsc --noEmit --incremental false`, `npm run build:static`.

Na raiz do repositório, executar `go test ./server -run 'TestBasicAuth|TestEgress|TestChatMention|TestValidatePassword|TestProductError|TestPasswordValidationCodes' -count=1`.

Ainda é necessário verificar manualmente no navegador: troca nas páginas de login/configurações, pesquisa de navegação, memorização após atualização e entre abas, as nove categorias de referência e rascunhos antigos em chinês, além do recolhimento da barra lateral e do layout móvel. As verificações automatizadas atuais não cobrem essas interações reais no navegador. O novo `screen-pages.test.cjs` cobre a renderização inicial em inglês de todas as páginas principais, a alternância ida e volta entre chinês e inglês, as abas de detalhes de tarefa, a tabela de vulnerabilidades e o Repeater com dados preenchidos, a existência dos recursos de texto fixo e a preservação de conteúdo do usuário.

Verificação complementar de 2026-11-10: as páginas de tarefas agendadas, lista de tarefas e notificações já migradas receberam verificações de textos codificados e chaves de recursos ausentes; cobrem janelas/histórico de mensagens do sistema de agendamento, resumos de arquivamento e limpeza de tarefas, campos de notificação e sintaxe de modelos de Webhook. A automação de navegador está indisponível no momento, portanto ainda não foram concluídos cliques reais e aceitação visual em telas estreitas.

Complemento da demonstração local: tarefas agendadas suportam criação, edição de nome/observações, pausa/ativação, exclusão e linha do tempo; agendamentos anexados na criação de tarefas também são salvos. Os aliases de tarefas de demonstração correspondem ao número usado pelo agendamento via numeric_id, evitando NaN na seleção. O estado da demonstração é mantido apenas na memória do runtime atual, sem executar tarefas agendadas reais.