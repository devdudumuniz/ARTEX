# Registro de Alterações

As mudanças importantes deste projeto são registradas neste arquivo, com formato baseado em [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/).

## [Unreleased]

## [0.3.31] - 2026-11-23

### Adicionado e Melhorado

- Adicionado backup e migração com um clique (#160): nas configurações do sistema, baixe um único arquivo de backup contendo banco de dados, workspace de tarefas, sessões, tráfego, evidências, pacotes de arquivamento, certificados MITM e skills, e restaure-o fazendo upload em outra instância. A restauração valida o backup primeiro e depois substitui tudo de forma integral na reinicialização; se a substituição do banco de dados falhar, os dados originais são preservados, e após uma interrupção a substituição de arquivos continua na próxima inicialização.
- Adicionado suporte nativo ao protocolo Google Gemini API (`gemini`) (#170): permite conexão direta ao Google AI Studio ou gateways nativos compatíveis, com suporte a chamadas em streaming e não-streaming, normalização automática de Base URL e obtenção da lista de modelos, além de complementar as descrições de configuração correspondentes na página de configurações e nas definições de tipo.
- Adicionada funcionalidade de limpeza com um clique de vulnerabilidades históricas na página de descobertas (#157): suporta a exclusão atômica de registros de vulnerabilidades e seus nós de exploração de origem, registros de reteste e relações de mesclagem via `DELETE /api/exploration/findings` nos escopos "Todos / Filtro atual / Selecionados", com bloqueio automático retornando 409 quando tarefas em arquivamento ou exclusão lógica são afetadas.
- Suporte a atualização a quente da concorrência de Workers de tarefas em execução (#171): os detalhes da tarefa permitem definir 0 (seguir global) ou 1–50; alterações na concorrência global de trabalho e no pool de Workers são sincronizadas para tarefas que seguem o global. O aumento de capacidade inicia Workers imediatamente, enquanto a redução aguarda a conclusão da intenção atual antes de encerrar, sem interromper o trabalho em execução; os detalhes exibem o número real de Workers ativos e o número alvo. A configuração é persistida e mantida na restauração após reinicialização.
- `PATCH /api/tasks/{id}` adiciona `worker_count`; a interface de tarefas retorna `worker_actual_count` (loop do pool ativo, incluindo Workers aguardando redução) e `worker_target_count` (número alvo efetivo), distinguindo-os de `in_flight` (número de intenções em execução).
- Atualização do README, complementando a identidade da marca ChainReactors, a descrição do branch upstream `Autumn-27/ARTEX` e avisos sobre licenciamento comercial e acordo de contribuição.

### Corrigido

- Corrigido o problema de tarefas em execução ainda usarem a configuração antiga do modelo do pool de Workers (#141): mesmo que o número de concorrência e o nome do slot não mudem, salvar uma nova vinculação de profile também substitui o Worker em tempo de execução; Workers ociosos com configuração antiga indisponível encerram imediatamente, Workers em execução alternam após concluir a intenção atual, e novas intenções não são mais capturadas pela vinculação antiga. A cadeia de modelos da tarefa não sobrescreve a vinculação explícita do pool de Workers, e intenções bloqueadas históricas não são reexecutadas automaticamente.
- Corrigido o problema do Repeater (Reenviador de Requisições) que reanalisava e normalizava a URL do alvo da requisição original (#163): frontend e backend separam scheme/authority do request-target original, evitando que caracteres especiais na query string sejam automaticamente codificados em percentual ou que segmentos de caminho `../` sejam colapsados.

## [0.3.30] - 2026-11-14

### Adicionado e Melhorado

- Adicionado servidor MCP: agentes externos podem visualizar tarefas e vulnerabilidades, criar tarefas, pausar/retomar tarefas e adicionar prompts via `/mcp` (Streamable HTTP). Oferece escopo de permissões de tokens de acesso, restrições empresariais, limites de tarefas, validade e revogação, além de auditoria de chamadas, lista de permissões de IP/CIDR de origem e configuração de proxy confiável. Desativado por padrão; este endpoint usa autenticação por token de acesso independente, não HTTP Basic Auth.
- Identificação unificada de requisições HTTP de saída: requisições Go e os dois templates de coleta Python selecionam aleatoriamente entre 20 User-Agents de navegadores desktop padrão, preservando variáveis de ambiente e sobrescrita explícita de cabeçalhos, com redirecionamentos e retentativas da mesma requisição reutilizando o valor selecionado. Esta mudança afeta apenas cabeçalhos de requisição HTTP.

### Corrigido

- A interceptação de comandos, além de corresponder ao JSON de entrada original da ferramenta, também corresponde a valores de string aninhados decodificados, corrigindo o problema de comandos perigosos não interceptados devido a quebras de linha, tabulações e aspas escapadas; preserva regras de JSON original e comportamento compatível com entradas não-JSON.
- Atualização de `go-mitmproxy` v1.9.2 → v1.9.5, corrigindo panic de ponteiro nulo quando o handshake SOCKS5 upstream falha; em caso de falha, retorna 502 e aciona normalmente o callback de falha do proxy.
- Corrigido o comando de cópia dos artefatos de build do frontend no README, evitando aninhamento de diretórios e criando o diretório de destino.

## [0.3.29] - 2026-11-11

### Adicionado e Melhorado

- Adicionado "stop-loss sem resultados" opcional: realiza uma verificação com base no tempo real de execução, número de vulnerabilidades independentes e nível mínimo, encerrando automaticamente e exibindo "Parado por falta de resultados" quando não atingido; pausas, filas e fora da janela de agendamento não contam tempo, o tempo é reiniciado após reviver, e é desativado por padrão. O estado de parada reutiliza `timeout`, e o gatilho `on_task_timeout` existente ainda é executado e pode consumir tokens.
- Adicionada navegação de arquivos somente leitura nos detalhes da tarefa, com suporte a navegação de diretórios, arquivos recentes, visualização de texto e imagens, download de arquivo único e download ZIP de diretório; exibe o título e status correspondentes ao diretório de intenção, e oferece interface em chinês e inglês.

### Corrigido

- A verificação sem resultados e a escrita de vulnerabilidades são serializadas, e o número de vulnerabilidades independentes é recalculado na mesma transação, evitando que tarefas que atingiram o requisito de resultados no momento crítico sejam erroneamente paradas.
- O resumo de perguntas paralelas é automaticamente repetido uma vez quando vazio, truncado ou muito longo, com subdivisão dos motivos de falha; resumos com falha não são gravados no cache, e as retentativas contam para o número original de chamadas, uso e limite de tempo.

## [0.3.28] - 2026-11-10

### Adicionado e Melhorado

- Adicionada interface em inglês e alternância de idioma, cobrindo páginas de tarefas, aprovações, configurações, notificações e tarefas agendadas, com tradução unificada de estados comuns, datas e mensagens de erro.
- A página de tráfego exibe o ID completo do tráfego, com suporte a busca por ID e cópia em ambiente HTTP; o Agent pode usar diretamente esse ID para ler tráfego existente.
- As estatísticas e a lista de vulnerabilidades usam os mesmos critérios de filtro, distinguindo vulnerabilidades independentes do número de registros brutos reportados.

### Corrigido

- Quando a sessão Basic Auth expira, a autenticação é restaurada na aba atual, evitando que requisições em segundo plano acionem repetidamente a caixa de autenticação do navegador e preservando o estado de login da aplicação.
- Corrigidos erros de execução na pré-visualização da interface em inglês, no ciclo de vida do grafo de cobertura e em algumas páginas, além de adicionar códigos de erro traduzíveis para erros de autenticação e sondagem de saída.

## [0.3.18] - 2026-10-12

### Revisão de Aprovação

- Adicionado snapshot de revisão de script, fornecendo ao modelo de revisão o caminho, tamanho, SHA-256 e código-fonte dos scripts referenciados diretamente; quando o snapshot está incompleto, a aprovação é forçada para revisão manual.
- Adicionada sessão de perguntas paralelas de aprovação, com suporte a perguntas contínuas baseadas no contexto de aprovação, e o modelo paralelo não pode executar ferramentas nem alterar o estado de aprovação.
- Adicionada busca de texto completo em registros de aprovação, localização precisa por número de aprovação, filtro por intervalo de datas e filtro combinado por status e origem da decisão.
- Corrigidos problemas de recorte da área de script nos detalhes de aprovação, exibição do estado de expansão do script e layout do chat após fechar o painel paralelo.

## [0.3.17] - 2026-10-10

### Tarefas Agendadas

- Adicionadas tarefas agendadas em estilo calendário, com suporte a criação, edição, ativação/desativação e exclusão de tarefas por regras de tempo.
- A lista de tarefas suporta visualização do status de agendamento e próxima execução, além de página de gerenciamento de tarefas agendadas.
- Suporte a filtro de tarefas agendadas por intervalo de datas, linha do tempo de execução em estilo calendário e operações de seleção em lote.
- Otimizada a exibição de execução imediata, origem da pausa e cores de status, com atualização da linha do tempo após mudanças no status de agendamento.

## [0.3.16] - 2026-10-09

### Controle de Acesso

- Adicionado controle de acesso HTTP Basic Auth opcional, configurável nas configurações do sistema, e corrigido o problema de persistência de configuração ocupando o lock de requisição.

### Mesclagem de Relatórios Duplicados da Mesma Vulnerabilidade

- O Reporter, após gerar relatórios independentes, julga o mesmo defeito real com base em evidências candidatas da mesma tarefa, mesclando quando claramente duplicado e submetendo sugestão de confirmação manual quando as evidências são insuficientes.
- Adicionadas pastas de vulnerabilidades expansíveis, relatório unificado, distribuição de níveis originais, estatísticas de vulnerabilidades independentes/registros reportados e histórico de mesclagem; cada relatório original, evidência e tráfego continua preservado.
- Suporte a organização manual de registros históricos selecionados, remoção de membros e prevenção de mesclagem automática repetida, com tarefas herdadas mantidas somente leitura.
- O relatório unificado usa validação de versão de evidência; a exportação usa o relatório unificado por padrão, podendo incluir sub-relatórios originais, com aviso claro e preservação dos materiais originais quando não gerado ou expirado.

## [0.3.15] - 2026-10-07

### Implantação e Manutenção de Releases

- Migração para o repositório independente `RuoJi6/ARTEX`, preservando o histórico de commits e branches original.
- A fonte de atualização online da página é `RuoJi6/ARTEX`; o GitHub Actions constrói pacotes para cinco plataformas e arquivos de verificação SHA256.
- Construção de imagens Docker Hub em runners nativos AMD64 e ARM64, com verificação de inicialização do programa, conexão com banco de dados e frontend embutido.
- Após validação das duas arquiteturas, publicação das imagens `v0.3.15`, `latest` e pacotes correspondentes.
- Compose e instruções de implantação usam a imagem deste repositório, complementando o método de migração para implantações existentes preservando dados.

### Interceptação

#### Funcionalidades Adicionadas

- **Nova regra de interceptação integrada "caminhos de API de exclusão"**: anteriormente, a regra destrutiva HTTP integrada só reconhecia o **método** DELETE, mas a maioria das APIs de exclusão de aplicações pode ser acionada com GET/POST, e chamadas como `curl 'http://t/api/user/delete?id=1'` realmente excluem dados do alvo. Agora foi adicionada uma regra `deny` cobrindo `/delete /del /remove /unlink /erase /destroy` (o verbo deve ser seguido por um separador, então `/delivery`, `/details`, `/delta` não são erroneamente interceptados). Instâncias existentes também a recebem após atualização, podendo ser desativada ou excluída em "Sistema → Interceptação de Comandos".
- **Consumo de tokens da aprovação de fallback do modelo visualizável separadamente**: as chamadas de aprovação anteriormente não tinham contabilização independente, sendo impossível saber quanto foi gasto. Agora são contabilizadas separadamente, com um novo cartão de uso abaixo do botão "Aprovação de fallback do modelo" em "Sistema → Interceptação de Comandos" — estatísticas acumuladas de cinco itens: número de chamadas, entrada, saída, leitura e escrita de cache, além de um mini gráfico de barras do consumo diário dos últimos 30 dias.

### Push de Vulnerabilidades

#### Funcionalidades Adicionadas

- **Descobertas de vulnerabilidades com suporte a push para IM**: nova página "Sistema → Push de Notificações", que pode enviar descobertas de varredura para seis canais: **DingTalk, Feishu, WeCom, Webhook genérico, Telegram, E-mail**. Múltiplas instâncias de cada tipo podem ser configuradas, cada uma com ativação/desativação, limitação de taxa e regras de filtro independentes.
- **Momento do push em dois modos: tempo real e resumo**: o modo tempo real envia item a item ao corresponder; o modo resumo agrega em uma mensagem por período global (padrão 30 minutos), com número de novos e distribuição de níveis no início. Para "alta severidade em tempo real, demais em resumo", basta criar dois canais com configurações separadas.
- **Regras de filtro em quatro dimensões**: nível mínimo de severidade, escopo de tarefa/ativo limitado, inclusão e exclusão de palavras-chave de tipo de vulnerabilidade (exclusão tem prioridade), e se recebe mudanças de status de tratamento (desativado por padrão). A mensagem tem botão "Ver detalhes", cujo endereço de destino é configurado pelo "endereço de retorno" global; se vazio, sem botão.
- **Histórico de entregas e reenvio manual**: lista o status, número de tentativas, motivo de falha e canal de cada entrega, com filtro por canal e status; itens com falha podem ser reenviados com um clique (o reenvio zera o contador de retentativas).
- **Credenciais de canal exibidas com máscara**: endereço de Webhook, chave de assinatura, Bot Token, senha SMTP etc. são exibidos apenas como valores mascarados com dica de sufixo; ao enviar, retornar o valor como está significa "não modificar", e limpar o campo exclui o campo.

#### Problemas Corrigidos

> Esta seção é a conclusão de uma rodada de auditoria de segurança após a versão inicial da funcionalidade; cada item foi primeiro reproduzido, depois corrigido e depois coberto por teste de regressão.

- **Corrigida a possibilidade de contornar a máscara "alterando o endereço de destino e mantendo as credenciais" (grave)**: a mesclagem de configuração preservava sempre o valor original do banco para "chaves não mencionadas", então alterar apenas o endereço e omitir as credenciais permitia que o servidor enviasse as credenciais reais do banco para qualquer endereço, de forma totalmente silenciosa. Agora, uma vez que o endereço de destino muda, cada campo de credencial deve se manifestar explicitamente — fornecer novo valor ou deixar explicitamente vazio indicando que não é mais necessário.
- **Corrigido o escape zero de conteúdo não confiável nos canais baseados em markdown**: títulos e resumos de vulnerabilidades vêm da saída do modelo, URLs de ativos vêm dos resultados de varredura; títulos construídos eram renderizados como links externos clicáveis no DingTalk / WeCom / Feishu, e a sintaxe de imagem era carregada pelo cliente na renderização, vazando o IP do leitor. Agora é feita unificação em linha única + escape de metacaracteres markdown, e o escape ocorre na saída de renderização de cada canal, não na função de título compartilhada.
- **Corrigida a superfície SSRF do endereço de entrega**: anteriormente endereços de loopback, rede interna e metadados de nuvem podiam ser entregues, e os primeiros 200 bytes do corpo de resposta de falha entravam em `last_error` e eram exibidos no histórico de entregas, constituindo uma primitiva de leitura semicega. Agora a proteção é feita na **fase de discagem**, cobrindo DNS rebinding, e rejeitando redirecionamentos entre hosts; endereços de loopback e link-local exigem `ARTEX_NOTIFY_ALLOW_LOCAL=1` explícito, enquanto redes privadas RFC1918 continuam permitidas (relés SMTP internos auto-hospedados são comuns).
- **Corrigido o vazamento de credenciais de push via mensagens de erro**: o `access_token` do DingTalk, a `key` do WeCom e o bot token do Telegram estão na URL, e em caso de falha de entrega a URL completa fluía para `last_error`, histórico de entregas, logs do servidor e dicas do frontend, em quatro lugares. Agora é feita desidentificação unificada, mantendo apenas `scheme://host` e a causa subjacente.
- **Corrigida a perda silenciosa causada por marcar todo o lote como entregue após truncamento da mensagem de resumo**: vulnerabilidades cortadas não estavam na mensagem nem na lista de falhas, mas o histórico de entregas mostrava sucesso. Agora o empacotamento é feito por **mensagem inteira**, marcando apenas as que couberam nesta, e as demais voltam à fila para a próxima sem consumir retentativas, com o cabeçalho da mensagem indicando quantas continuarão na próxima.
- **Corrigido o filtro silenciosamente ineficaz por erro de digitação no limite de nível mínimo**: quando `min_severity` era escrito como `hgih`, o ordinal de nível desconhecido era 0, e a decisão degenerava para sempre verdadeira, fazendo o usuário pensar que só recebia alta severidade quando na verdade todas as vulnerabilidades eram enviadas ao grupo. Agora o valor é validado no caminho de escrita e os valores possíveis são listados.
- **Corrigido `rate_per_min = 0` (sem limitação) inalcançável**: a camada de escrita no banco alterava silenciosamente o 0 explícito para o valor padrão, fazendo o operador pensar que liberou a limitação quando na verdade continuava limitado. O valor padrão passou a ser preenchido na camada de interface quando o campo está ausente.
- **Corrigido o canal de resumo contornando completamente o token bucket**: `rate_per_min` não tinha efeito algum no modo digest. Agora o número de itens retirados é limitado simultaneamente pela cota da rodada e pelo limite superior em memória.
- **Corrigido o tratamento de falhas julgado pelo número máximo de tentativas de todo o lote, fazendo entregas antigas arrastarem novas**: uma entrega antiga já retentada duas vezes arrastava entregas totalmente novas do mesmo lote para failed, e novas vulnerabilidades eram permanentemente perdidas sem nenhuma retentativa. Agora a decisão é item a item.
- **Corrigidas entregas de snapshot não analisável em lote de resumo marcadas silenciosamente como sucesso**: esses itens eram pulados na fase de renderização, mas contados como sucesso junto com o lote. Agora são explicitamente marcados como falha com o motivo.
- **Corrigido o número de entregas por rodada de um canal podendo exceder a duração do lease**: em implantação multi-instância, linhas com lease expirado eram reivindicadas novamente, reenviadas e com tentativas incrementadas em dobro. Agora o limite por rodada é derivado de "lease / timeout único", com asserções fixando a relação entre essas constantes.
- **Corrigido o truncamento do Telegram podendo cortar entidades HTML**: o truncamento evitava apenas tags pela metade, não fragmentos de entidades como `&amp`, e o analisador podia rejeitar a **mensagem inteira**. Agora ambos são evitados.
- **Corrigido o canal de e-mail julgando falhas SMTP temporárias como permanentes**: 4xx como greylist `450` são rejeições temporárias que deveriam ser retentadas depois, mas eram sempre julgadas fatais, fazendo servidores com greylist falharem toda entrega na primeira tentativa. Agora o primeiro dígito do código de resposta distingue: 4xx retentável, 5xx falha permanente.
- **Corrigido o envio de estruturas aninhadas realmente gravando o literal da máscara no banco**: campos de objeto como `webhook.headers` só podem ser mascarados ou enviados por inteiro, e inserir o sentinela de máscara dentro do objeto era armazenado como valor real, causando falha silenciosa de autenticação. Agora esse envio é explicitamente rejeitado.

#### Notas de Design

- **A transação de escrita de vulnerabilidade faz apenas um INSERT cego**: `notification_events` e a vulnerabilidade são gravados na mesma transação, garantindo consistência atômica ao commitar. Este INSERT deliberadamente não lê a tabela de canais nem executa as regras de filtro do usuário, e é envolvido por `SAVEPOINT` — caso contrário, uma condição de filtro mal configurada poderia abortar a transação e impedir que vulnerabilidades de alta severidade fossem gravadas.
- **Entrega usa reivindicação por lease em vez de transação longa**: após `FOR UPDATE SKIP LOCKED`, a linha é marcada como `sending` e `next_attempt_at` é empurrado para o futuro como lease, sem manter lock de banco durante a entrega; linhas deixadas por queda de processo são reivindicadas novamente após o lease expirar, com autocura e sem retentativas infinitas.
- **Limitação de taxa não consome orçamento de retentativas**: primeiro calcula-se a cota da rodada pelo token bucket, depois reivindica-se essa quantidade. A ordem inversa faria entregas bloqueadas pela limitação contarem uma tentativa à toa, esgotando o orçamento de três tentativas apenas esperando e caindo em falha.

### Infraestrutura de Testes

#### Problemas Corrigidos

- **Corrigida a permanência de ativos por ordem de limpeza no caso de atribuição de ICP empresarial**: `defer d.Close()` executa primeiro no retorno da função e `t.Cleanup` depois, então as instruções de limpeza caíam todas em conexão já fechada, e os erros eram descartados, deixando ativos de teste e empresas permanentemente no banco, além de fazer outros casos que asseguram contagem de ativos falharem sem motivo. Agora o fechamento da conexão também passa por `t.Cleanup` registrado antes, e falhas de limpeza são expostas.

### Tráfego

#### Funcionalidades Adicionadas

- **Lista de tráfego com busca de conteúdo, filtro por caminho / código de status / comprimento e ordenação de colunas**: a linha de filtro suporta filtro por **conteúdo da resposta** (via índice de texto completo), **caminho**, **código de status** (valor exato ou bucket como `2xx`), **intervalo de comprimento de resposta**, e o cabeçalho permite ordenar por tempo, código de status e comprimento de resposta, com preferência de ordenação salva localmente. Dois novos índices são adicionados, entrando em vigor automaticamente após atualização de instâncias existentes; o contrato de query da ferramenta Agent não foi alterado.
- **Novo "Limpar tudo" na lista de tráfego**: exclui todos os registros de tráfego de uma vez (ignorando o filtro atual) e limpa diretórios de host históricos que o índice não registra mais, seguido de uma compactação completa com aviso de quanto espaço foi realmente liberado. Evidências de tráfego já vinculadas a vulnerabilidades ficam em banco de evidências separado e não são afetadas.

#### Problemas Corrigidos

- **Corrigido o espaço em disco não liberado após excluir tráfego**: o banco de índice não habilitava `auto_vacuum` na criação, então o arquivo nunca encolhia; o índice de texto completo era `contentless_delete`, e `DELETE` apenas gravava tombstone sem recuperar os postings originais — excluir tráfego na verdade aumentava o índice (medido: captura de 6MB de corpo → índice de 16MB, ainda 16MB após excluir tudo). Agora novos bancos de índice habilitam `auto_vacuum=incremental`, e após cada exclusão é executada em segundo plano a fusão do índice de texto completo e recuperação incremental em blocos, devolvendo espaço ao sistema gradualmente (mesmo cenário cai para 104KB); a recuperação libera o lock de escrita entre blocos, sem bloquear a gravação de tráfego.

> Nota de atualização: `auto_vacuum` só pode ser definido na criação do banco, então **o banco de índice de instâncias existentes permanece no modo antigo**, e a recuperação incremental é no-op nele (uma linha de aviso é impressa na inicialização). Nesses bancos, o crescimento de tombstone já foi contido após a atualização, e o volume já ocupado pode ser recuperado uma vez com "Limpar tudo" — essa etapa converte o banco para o modo de recuperação incremental, e a partir daí as exclusões diárias passam a funcionar sozinhas.

### LLM

#### Problemas Corrigidos

- **Corrigido o cabeçalho de sessão personalizado não funcionando no caminho de "chamada LLM única"**: a decomposição de objetivos (rodada 0) e a compactação de nós frios são chamadas únicas sem transcript store, sem session id no context, então o gateway não conseguia ler o cabeçalho — em endpoints como opencode zen que retornam 400 direto sem o cabeçalho, o sintoma era "falha na rodada 0, mas rodadas subsequentes do planner completamente normais". Agora esses dois caminhos recebem explicitamente um session id estável por exploração, e o uso de tokens passa a ser corretamente atribuído à exploração correspondente (antes não era registrado).

### Ferramentas

#### Problemas Corrigidos

- **Corrigido o truncamento de saída de MCP e ferramentas personalizadas não funcionando, com resultados grandes estourando o contexto**: o retorno de ferramentas MCP não passava por truncamento algum, e ferramentas personalizadas HTTP, por receberem contexto de ferramenta vazio, sempre usavam os 6000 caracteres fixos em vez do limite configurado na sessão. Agora ambos os caminhos passam por `actool.Capture`: truncamento conforme `MaxOutputChars` da sessão (padrão 30000), e quando `ToolOutputDir` está configurado, a saída completa é transbordada para disco, deixando na mensagem apenas o trecho inicial e o ponteiro do arquivo.
- **Atualização do norma para v0.4.3**: a camada harness executa `CaptureOnce` de forma unificada, e qualquer ferramenta (incluindo futuras) não estourará mais o contexto por falta de truncamento.

### Implantação

#### Problemas Corrigidos

- **Corrigido o fluxo de atividades não conectar em implantação com proxy reverso**: o endereço SSE era montado incondicionalmente como `${hostname}:8787`, e em implantações com proxy reverso para 443 a página carregava de `https://domínio/` mas o SSE apontava para a porta 8787 não exposta publicamente, causando reconexões repetidas do fluxo de atividades. Agora distingue-se por `NODE_ENV`: produção usa mesma origem por padrão, apenas `next dev` mantém `:8787` para contornar o buffering de SSE do Next.js; a porta de sobrescrita `NEXT_PUBLIC_SSE_BASE` é preservada. O README complementa instruções de implantação com proxy reverso.

### Descobertas

#### Problemas Corrigidos

- **Corrigida a ausência de barra de rolagem quando a lista de ativos transborda na visão "por ativo"**: o cartão externo só tinha `max-height` sem altura definida, então a altura percentual do viewport de rolagem não era resolvida, e com muitos ativos a lista estourava o cartão ou era cortada sem rolagem. Agora o limite de altura é aplicado diretamente ao contêiner de rolagem nativo da árvore de ativos, adaptando-se à altura da janela.

### Banco de Dados

#### Problemas Corrigidos

- **Limite superior definido para o pool de conexões**: `database/sql` por padrão não limita o número de conexões que a aplicação pode abrir, criando incondicionalmente quando não há conexão ociosa no pool, até bater no `max_connections` do PostgreSQL (padrão 100) e ser rejeitado. Agora o teto é 32, e consultas em excesso passam a aguardar conexão ociosa, manifestando-se como lentidão em vez de erro sob a mesma carga; se `max_connections` foi reduzido, é preciso reduzir junto.
- **Aumento da taxa de reutilização de conexões**: o valor padrão de `MaxIdleConns` é 2, então conexões acima de 2 concorrentes eram fechadas ao terminar e a próxima requisição refazia o handshake TCP e de autenticação do PostgreSQL. Agora o limite de ociosas é igual ao limite total, com vida útil de 30 minutos e eliminação por ociosidade de 5 minutos, permitindo que o pool substitua naturalmente conexões ruins de longa duração.

### Contribuidores

- [@Autumn-27](https://github.com/Autumn-27)

## [0.3.14] - 2026-09-24

### Lista de Tarefas

#### Funcionalidades Adicionadas

- **Nova coluna "Vulnerabilidades" na lista de tarefas**: exibe as quantidades por severidade 严 / 高 / 中 / 低 (Crítica / Alta / Média / Baixa), com faixas não zero coloridas por severidade, permitindo ver de relance a escala e distribuição de vulnerabilidades de cada tarefa.

#### Funcionalidades Alteradas

- **Largura das colunas "Descrição / Objetivo" reduzida**: conteúdo muito longo é omitido, com visualização completa ao passar o mouse, reduzindo o espaço horizontal ocupado por textos longos na lista.

### Grafo de Exploração e Visão Geral da Situação de Planejamento

#### Funcionalidades Alteradas

- **Visão geral da situação de planejamento (graph_overview) simplificada e limites de quantidade definidos para cada lista**: fatos recentes, intenções encerradas, intenções pendentes, resumos de zona fria e detalhes de vulnerabilidades confirmadas passam a usar "última janela + contagem de fallback", com itens não exibidos consultáveis sob demanda; reduz significativamente o volume de contexto LLM por rodada e evita inflação de contexto em tarefas longas (a zona fria da visão geral de tarefas relacionadas também é limitada).

#### Problemas Corrigidos

- **Eliminada a aresta duplicada reversa entre digest e finding no grafo de exploração após dobrar nós frios**.

###