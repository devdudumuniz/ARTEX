# Investigação de identificadores de requisições HTTP

Esta verificação cobre as requisições HTTP em Go do repositório, scripts Python / JavaScript, scripts de instalação, exemplos de frontend, bem como a implementação real de WebFetch / WebSearch do norma v0.4.3 em uso. O escopo da investigação inclui variantes de capitalização do User-Agent, construção de cabeçalhos de requisição, encaminhamento por proxy, redirecionamentos e nova tentativa de conexão direta após falha do proxy.

## Já tratado

| Canal | Resultado da investigação e tratamento |
|---|---|
| WebFetch integrado | O SDK fixa `norma/0.4` na requisição inicial e nas de nova tentativa. worker, planner, main e chat usam o adaptador local por meio da entrada unificada de sessão; preservam o schema de ferramentas do SDK, permissões, limites de recursos estáticos, proxy, validação de CA e saída HTML / RECON. |
| Preenchimento automático de ativos | Removido `artex-enrich/1.0`; a sondagem HTTP usa a política unificada. |
| Sondagem de conectividade de saída | Descoberto adicionalmente `artex-egress-probe/1.0`, removido e integrado à política unificada. |
| Coleta estática / template de crawler de mesma origem | Removidos `spa-api-recon` / `spa-api-recon spider`, evitando que o urllib preencha automaticamente seu próprio UA padrão; entrada, download, redirecionamento e nova tentativa usam a mesma configuração. |
| Ferramenta HTTP personalizada | Originalmente não havia UA exclusivo do ARTEX, mas quando não definido o Go preenchia o valor padrão. Agora adota a política unificada, com prioridade para cabeçalhos explícitos do template. |
| Repetidor de requisições | Originalmente não havia UA exclusivo do ARTEX. Agora adota a política unificada, com prioridade para cabeçalhos explícitos do usuário (incluindo valores vazios), mantendo a capacidade de configuração da requisição original. |
| Proxy de gravação | Ao encaminhar requisições sem UA, o Go insere o identificador padrão do cliente. Agora preserva a semântica de omissão explícita, não exibindo na gravação o cabeçalho vazio interno usado para suprimir o valor padrão. Preserva o UA aleatório ou fixo já escolhido pelo cliente. |
| Auto-atualização do GitHub | Descobertas adicionalmente duas ocorrências de `artex-selfupdate` compartilhadas entre consulta de versão, download de checksum e pacote de release. Ambas removidas; em conjunto com as demais requisições, adotam amostra aleatória de navegador ou UA não vazio configurado explicitamente, sem o nome padrão ARTEX. |
| Mock de frontend | `ARTEX-worker/1.0` era apenas texto HTTP de exemplo e não dispara requisições; a linha foi removida para evitar confusão. |

## Configuração

Por padrão, adota-se a abordagem de pool de UA aleatório; Go e os dois templates Python independentes incorporam as mesmas 20 amostras completas de UA de navegador, cobrindo os formatos padrão de desktop de Chrome / Edge / Firefox / Safari. Seleciona-se uma amostra completa aleatória, permitindo repetição, sem concatenar versões aleatórias e sem chamar serviços de IA.

Em 2026-11-11, as amostras foram verificadas e atualizadas, adotando o formato padrão das versões estáveis recentes dos principais navegadores:

| Navegador | Versão | Plataforma | Quantidade |
|---|---|---|---|
| Chrome | 154 / 155 / 156 / 157 | Windows / macOS / Linux | 12 |
| Edge | 156 / 157 | Windows / macOS | 4 |
| Firefox | 159 | Windows / macOS / Linux | 3 |
| Safari | 27.1 | macOS | 1 |

Preservam-se os campos normais de redução de UA dos navegadores (como `0.0.0` do Chrome e a versão congelada do macOS), sem adicionar nome de ferramenta, modelo de dispositivo aleatório, marcadores de extensão ou sufixos personalizados. "Comum" refere-se ao formato padrão de UA dos principais navegadores, não significando que a proporção de uso desses 20 itens nos sites-alvo tenha sido medida; o tipo e a versão do navegador ainda podem ser lidos a partir do UA.

Referências de formato e versão:

- [Chromium UA Reduction](https://www.chromium.org/updates/ua-reduction/)
- [Registro de releases estáveis do Chrome](https://chromereleases.googleblog.com/search/label/Stable%20updates)
- [Formato de UA do Edge](https://learn.microsoft.com/en-us/microsoft-edge/web-platform/user-agent-guidance)
- [Registro de releases estáveis do Edge](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-relnote-stable-channel)
- [Formato de UA do Firefox](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/User-Agent/Firefox)
- [Registro de release do Firefox 159](https://www.firefox.com/en-US/firefox/159.0/releasenotes/)
- [Registro de release do Safari 27.1](https://developer.apple.com/documentation/safari-release-notes/safari-27_1-release-notes)

- Go sorteia uma vez por requisição HTTP lógica; o WebFetch sorteia novamente a cada chamada de ferramenta, e redirecionamentos, requisições via proxy e nova tentativa de conexão direta após falha reutilizam o mesmo valor.
- Os scripts Python sorteiam uma vez por execução, e entrada, download concorrente de recursos e novas tentativas reutilizam o mesmo valor; chamadas independentes a `fetch()` escolhem separadamente a cada chamada.
- `ARTEX_HTTP_USER_AGENT` não vazio e válido sobrescreve o valor aleatório; vazio, apenas espaços ou valor inválido recai no pool aleatório. Go usa a fonte criptográfica aleatória do sistema; se a fonte aleatória falhar, mantém a primeira amostra válida não vazia do pool.
- Em Python, `--user-agent VALUE` tem prioridade sobre a variável de ambiente, e `--user-agent ''` ainda omite explicitamente; UA fornecido explicitamente por ferramenta HTTP personalizada / repetidor (incluindo valor vazio) também tem prioridade, preservando o controle da requisição original.
- Valores fixos aceitam apenas ASCII imprimível, removendo espaços no início e no fim; caracteres de controle e valores não ASCII recaem no pool aleatório, prevenindo injeção de cabeçalho.

Após reiniciar o serviço Go, a nova configuração é usada; no Docker, recrie o contêiner após definir em `.env`. Ao executar diretamente os templates Python, herda-se a variável de ambiente de mesmo nome. As dicas de OPSEC do agent foram sincronizadas para evitar conflito entre dicas antigas e a política aleatória da plataforma; diante de anomalias como limitação de taxa, ainda se interrompe, sem continuar na mesma direção trocando de UA.

A randomização de UA não altera sincronizadamente TLS, Cookie ou outras características do navegador, não garantindo que o cliente seja irreconhecível; proxies de saída de terceiros também podem reescrever os cabeçalhos de requisição.

## Outros canais e limites verificados

| Canal | Resultado |
|---|---|
| Busca online do SDK | O backend DDGS do norma contém UA fixo de navegador Firefox 128, sem o nome ARTEX / norma; é enviado apenas ao serviço de busca, sendo uma estratégia de compatibilidade da dependência, não alterada e não controlada por esta variável de ambiente. Brave / Tavily e a busca DeepSeek não apresentaram UA exclusivo do ARTEX. |
| Automação de navegador / runtime_harvest.js | Utiliza os cabeçalhos de requisição do navegador; o encaminhamento em tempo de execução copia os cabeçalhos capturados, sem UA ARTEX codificado. |
| Requisições LLM / lista de modelos / JEV | Não foi encontrado UA ARTEX codificado; ainda pode haver identificadores de bibliotecas HTTP, SDKs, protocolos de serviço e personalizados pelo usuário, não se aplicando a configuração de tráfego-alvo. |
| MCP HTTP / SSE | Não foi encontrado UA ARTEX; cabeçalhos personalizados explícitos são preservados. O corpo de inicialização do protocolo ainda contém `clientInfo.name = artex`, que é a autoidentificação de protocolo junto ao serviço MCP configurado pelo usuário, não alterada nesta ocasião. |
| Webhook / notificação | Não foi encontrado UA ARTEX codificado; preservam-se cabeçalhos personalizados do usuário e o comportamento padrão do cliente. |
| Script de instalação | Não foi encontrado UA ARTEX; o curl que obtém o script de instalação do Docker ainda usa sua identidade nativa. Comandos externos e scripts criados pelo usuário não são assumidos por esta política. |
| phpfinger | O repositório não inclui seu código-fonte, impossibilitando verificar o valor padrão; é necessário configurar via `--user-agent` na ferramenta independente. |

O `X-Artex-Auth` nas respostas do servidor ainda é usado pelo frontend para identificar o estado não autenticado de Basic Auth, sendo um protocolo de resposta do próprio site ao visitante; não é um cabeçalho de requisição enviado ao site-alvo. Esta ocasião não altera esse protocolo, nem promete eliminar características de páginas do servidor, API, TLS ou outros traços de tráfego.

## Verificação de regressão

- Go: verificação de cabeçalhos HTTP reais em linha, seleção de amostra aleatória / sobrescrita por valor fixo / valor vazio explícito, proxy e nova tentativa de conexão direta após falha, redirecionamento, confiança de CA, limites de recursos estáticos, parsing HTML / RECON, registro de sessão do agent, sobrescrita por ferramenta personalizada / repetidor, consulta e download de auto-atualização e gravação de proxy.
- Python: serviço HTTP local verifica aleatório padrão / variável de ambiente / sobrescrita por CLI / valor vazio explícito, valores de cabeçalho inválidos, redirecionamento, preservação de Cookie e geração de artefatos; sem acesso a alvos reais.

Comandos locais:

```sh
go test ./internal/httpidentity ./internal/webfetch ./enrich ./agent ./selfupdate ./traffic
go test ./server -run 'TestProbe|TestRepeater|TestRunHTTPTool|TestHTTPTool|TestTargetHTTPIdentity' -count=1
go test -race ./internal/httpidentity ./internal/webfetch ./enrich ./traffic
python3 -m unittest discover -s skills/api-recon/scripts -p 'test_*.py' -v
```

As regressões específicas acima, a verificação de race do Go e os 3 testes Python passaram. A regressão após a expansão do pool também verificou exatamente 20 amostras não duplicadas, seleção item a item e consistência das amostras entre Go e os dois templates Python.

Em 2026-11-11, usando o PostgreSQL local fornecido pelo projeto, executou-se `go test ./... -count=1 -p 1 -timeout 180s` em um banco de teste independente recém-criado, excluído após o uso. A suíte completa não passou integralmente:

- Falharam `TestGraphOverviewExpandsAssociatedCompanyScope`, `TestCaptureApprovalLifecycle` do `agent` e `TestInterceptApprovalFilters`, `TestSideTaskArchiveVersions` do `db`; as mesmas falhas foram reproduzidas em uma cópia independente do commit original `17c2fc5` e em outro banco de teste recém-criado.
- Na primeira execução do `server`, 3 casos reportaram `directory not empty` na fase de limpeza de diretório temporário, envolvendo `TestInheritedActivityDetailAndRelationDeletion`, `TestTaskMetadataPatchReturnsRenameAndPin`, `TestTaskMetadataPatchGlobalAssetSharing`, não sendo falhas de asserção de UA. Ao executar novamente a suíte completa do `server` em um banco isolado recém-criado, esses 3 itens passaram, mas `TestCoreTaskLifecyclePG` reportou `expected goal nodes seeded, got 0`. A suíte completa do `server` do commit original passou; após as modificações, a suíte completa do `server` ainda não obteve resultado totalmente verde.