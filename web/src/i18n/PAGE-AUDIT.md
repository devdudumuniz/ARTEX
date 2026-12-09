# Verificação de internacionalização da interface página por página

Atualizado: 2026-11-10. Escopo: textos fixos da interface, rótulos, textos auxiliares, validações e exibição de datas. Prompts/saídas de IA, corpo de relatórios, dados do usuário, comandos e respostas de requisição permanecem no original.

**Cliques reais no navegador: todos pendentes de aceitação.** A ferramenta atual proíbe o uso de navegador local; o navegador integrado especificado também retorna desabilitado. Os "aprovado" abaixo referem-se apenas à renderização automatizada de componentes React reais no Node, e não representam validação de layout, cliques ou carregamento de dados no navegador.

| Página | Migração do código de UI fixa | Renderização inicial em inglês e alternância PT/EN | Cliques reais |
| --- | --- | --- | --- |
| Painel `/dashboard` | Integrado | Aprovado | Pendente de aceitação |
| Conversa `/chat` | Integrado | Aprovado | Pendente de aceitação |
| Tarefas `/function/tasks` | Integrado | Aprovado | Pendente de aceitação |
| Detalhes da tarefa `/function/tasks/detail` | Integrado | Estado de carregamento inicial aprovado; renderização independente das 11 subabas aprovada; inclui lista de inteligência vazia e lista com dados | Pendente de aceitação |
| Tarefas agendadas `/function/schedules` | Integrado | Aprovado | Pendente de aceitação |
| Descobertas `/function/findings` | Integrado | Aprovado; inclui verificação separada de tabela com dados | Pendente de aceitação |
| Detalhes da descoberta `/function/findings/detail` | Integrado | Estado de carregamento inicial aprovado | Pendente de aceitação |
| Detalhes da consolidação `/function/findings/case` | Integrado | Estado de carregamento inicial aprovado | Pendente de aceitação |
| Tráfego `/function/traffic` | Integrado | Aprovado | Pendente de aceitação |
| Reenvio de requisição `/function/repeater` | Integrado | Renderização independente do estado de carregamento inicial, salvamento de rascunho e navegação aprovada | Pendente de aceitação |
| Execução de ferramentas `/function/commands` | Integrado | Aprovado | Pendente de aceitação |
| Gravação de LLM `/function/llm-records` | Integrado | Aprovado | Pendente de aceitação |
| Ativos `/function/assets` | Integrado | Aprovado | Pendente de aceitação |
| Sincronização de ativos `/function/sync` | Integrado | Aprovado | Pendente de aceitação |
| Espaço de trabalho `/function/workspace` | Integrado | Aprovado | Pendente de aceitação |
| LLM `/system/llm` | Integrado | Aprovado | Pendente de aceitação |
| Agent `/system/agents` | Integrado | Aprovado | Pendente de aceitação |
| Detalhes do Agent `/system/agents/detail` | Integrado | Aprovado | Pendente de aceitação |
| MCP `/system/mcp` | Integrado | Aprovado | Pendente de aceitação |
| Skill `/system/skills` | Integrado | Aprovado | Pendente de aceitação |
| Ferramentas `/system/tools` | Integrado | Aprovado | Pendente de aceitação |
| Interceptação de comandos `/system/intercept` | Integrado | Aprovado | Pendente de aceitação |
| Registros de aprovação `/system/intercept/approvals` | Integrado | Aprovado; inclui verificação de perguntas rápidas de bypass em PT/EN e envio da pergunta original | Pendente de aceitação |
| Interceptação de ativos `/system/intercept/assets` | Integrado | Aprovado | Pendente de aceitação |
| Logs `/system/logs` | Integrado | Aprovado | Pendente de aceitação |
| Notificações `/system/notify` | Integrado | Aprovado | Pendente de aceitação |
| Configurações `/system/settings` | Integrado | Aprovado | Pendente de aceitação |

Subabas de detalhes da tarefa: Sessão, Visão geral, Grafo de exploração, Transmissão, Descobertas, Reteste, Ativos de teste, Mapa de cobertura de ativos, Aprovações de interceptação, Relatório, Inteligência. A aba Inteligência reutiliza o IntelligencePanel compartilhado; foram adicionadas verificações de resposta real da API de demonstração, renderização de lista com estado de carregamento injetado e aviso de resposta anômala. Essas verificações não representam cliques reais no navegador.

O mapa de cobertura de ativos possui ainda uma verificação de regressão de ciclo de vida: usa effect/callbacks de componentes reais e eventos G6 simulados, cobrindo evento de inicialização de viewport anterior à primeira renderização, saída durante carregamento dinâmico, saída antes da primeira renderização e saída durante centralização/restauração. A viewport só é lida após a primeira renderização ser concluída na instância atual; ao sair, os eventos são desvinculados primeiro e as referências são limpas. Essas verificações não incluem aceitação visual ou de interação do canvas real.

Omissões encontradas e corrigidas pela verificação de renderização automatizada: opções de severidade na página principal de descobertas, nas descobertas dentro da tarefa e no reteste dentro da tarefa ainda eram exibidas a partir de constantes em chinês; funções auxiliares de data fixavam o chinês; textos de arestas do grafo de exploração ficavam em cache após a alternância; o agrupamento padrão do Repeater mantinha o chinês; o nome padrão do Agent integrado estava em chinês. Os dados originais não são reescritos por isso.

Aceitação restante: navegar item por item, filtrar, abrir detalhes, expandir linhas, cada modal de confirmação de adição/edição/exportação/exclusão, memorização de idioma após atualização, telas estreitas e textos longos em inglês; é necessário ter operação de navegador disponível. Erros de negócio/eventos de sistema do backend, nomes fixos de colunas em exportações CSV/Markdown e corpo padrão de push ainda precisam ser complementados. O corpo dos logs mantém o registro original; atualmente apenas os controles da interface de logs são traduzidos.