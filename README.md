<div align="center">

# ARTEX

Sistema autônomo de testes de penetração com IA (backend em Go + frontend em Next.js)

<p>
  <a href="https://www.chainreactors.ai" target="_blank" rel="noopener noreferrer">
    <img src="screenshots/chainreactors.png" alt="ChainReactors" height="45" />
  </a>
</p>

🌐 **Demo online**: [https://artex-demo-ruoji6.vercel.app/](https://artex-demo-ruoji6.vercel.app/)

</div>

Este repositório ([RuoJi6/ARTEX](https://github.com/RuoJi6/ARTEX)) é um fork de [Autumn-27/ARTEX](https://github.com/Autumn-27/ARTEX), mantendo o histórico original de commits e a licença AGPL-3.0 do upstream, e agora é mantido continuamente pela [ChainReactors](https://www.chainreactors.ai). Os pacotes de lançamento do programa são baixados a partir das Releases deste repositório, e a imagem Docker [ruoji6/artex](https://hub.docker.com/r/ruoji6/artex) é construída e publicada pelo GitHub Actions deste repositório.

---
## Agradecimentos
Equipe de Segurança Mist

洺熙

wowo


## Prévia das capturas de tela

> Para a interação completa, consulte a [Demo online](https://artex-demo-ruoji6.vercel.app/).

| Painel (visão geral / consumo de Token / fluxo de atividades) | Lista de tarefas |
| :---: | :---: |
| ![Painel](screenshots/dashboard.png) | ![Tarefas](screenshots/tasks.png) |

| Tarefa · Processo de execução (sessões / chamadas de ferramentas) | Cadeia de exploração |
| :---: | :---: |
| ![Processo de execução](screenshots/sessions.png) | ![Cadeia de exploração](screenshots/graph.png) |

| Descobertas | Ativos |
| :---: | :---: |
| ![Descobertas](screenshots/findings.png) | ![Ativos](screenshots/assets.png) |

| Mapa de cobertura de ativos (layout direcionado por força · testados destacados · nós recolhíveis/expansíveis) |
| :---: |
| ![Mapa de cobertura de ativos](screenshots/assets_test.png) |

| Gravação de tráfego | Conversa com humano no circuito |
| :---: | :---: |
| ![Tráfego](screenshots/traffic.png) | ![Conversa](screenshots/chat.png) |

| Gerenciamento de Agent | Configuração de LLM |
| :---: | :---: |
| ![Agent](screenshots/agents.png) | ![LLM](screenshots/llm.png) |

| Interceptação e aprovação | Logs do backend |
| :---: | :---: |
| ![Interceptação](screenshots/intercept.png) | ![Logs](screenshots/logs.png) |


---

## Detalhes do registro de aprovação

O "Registro de aprovações" global, a "Interceptação e aprovação" dentro das tarefas e os cartões de aprovação nas conversas suportam expansão para visualizar detalhes. A estrutura de exibição é baseada no
[componente de detalhes de aprovação do AegisHook](https://github.com/RuoJi6/AegisHook/blob/main/web/src/components/CallDetail.vue), mantendo os componentes e o tema do ARTEX:


## Sincronização de ativos (ScopeSentry)

Suporta sincronização direta de dados de ativos a partir do [ScopeSentry](https://github.com/Autumn-27/ScopeSentry), eliminando a coleta duplicada:

- Na página "**Sincronização de ativos**", preencha o endereço e a API Key do ScopeSentry para conectar a fonte de dados;
- Selecione os alvos e tipos de ativos a sincronizar (domínio / subdomínio / IP / porta / site / endpoint…) por dimensão de **projeto** ou **tarefa**;
- Importe com um clique e mescle conforme o escopo de ativos da empresa, entrando diretamente no grafo de ativos do ARTEX para uso na exploração pelo agent.

---

## Implante sua própria Demo online (atualizada automaticamente com as Releases oficiais)

A Demo executa apenas o frontend `web/`, com `NEXT_PUBLIC_MOCK=1` habilitado na construção, sem necessidade de Go, PostgreSQL ou chaves de modelo. A interface usa dados simulados e não executa varreduras reais.

Fluxo de publicação: os pacotes do programa da versão oficial, o `SHA256SUMS` e a imagem Docker são todos publicados com sucesso → o job `demo` do `release.yml` chama o `demo.yml` → faz checkout do commit da tag dessa versão → constrói o frontend Mock → implanta no domínio de produção fixo da Vercel. Pushes comuns na main, criação apenas de tags, publicações com falha, rascunhos e versões de pré-lançamento não atualizam a Demo. Os dados de demonstração de novas funcionalidades ainda precisam ser mantidos de forma sincronizada pelos mantenedores em `web/src/lib/mock/`.

### Configuração inicial da Vercel

1. Crie um projeto vazio na sua conta da Vercel e defina o nome (por exemplo, `artex-demo-ruoji6`). Mantenha o **Git desconectado** para evitar implantações automáticas a cada commit. O `web/vercel.json` também desabilita a implantação automática via Git.
2. Em **Settings → Build and Deployment**, selecione **Next.js**, Node.js **22.x**, o comando de instalação pode ser substituído por `npm ci`, o comando de build como `npm run build`, e mantenha o Output Directory padrão. **Deixe o Root Directory vazio**: este workflow chama a Vercel CLI a partir do diretório `web/` já obtido no checkout, portanto não se deve preencher outra camada `web`.
3. Nas **Environment Variables** do projeto, adicione `NEXT_PUBLIC_MOCK=1`, aplicando ao menos em **Production**. Não defina `NEXT_EXPORT=1` nem preencha conexão de banco de dados ou chaves de modelo.
4. Em **Settings → General** do projeto, copie o **Project ID**; em **Settings → General** da equipe, copie o **Team ID** (correspondente a `VERCEL_ORG_ID`). Confirme que o domínio de produção a ser usado está em **Domains**.
5. Em **Account Settings → Tokens** da Vercel, crie um Token de implantação, selecionando o escopo da equipe onde o projeto está e definindo um prazo de validade adequado. Salve-o diretamente em **Settings → Secrets and variables → Actions → Secrets** do repositório GitHub, com o nome `VERCEL_TOKEN`. Não grave o token no repositório, no README ou em conversas; atualize este Secret após o vencimento.

Na mesma página de configurações do GitHub, em **Variables**, adicione:

| Variável | Valor |
| --- | --- |
| `VERCEL_ORG_ID` | Vercel Team ID |
| `VERCEL_PROJECT_ID` | Vercel Project ID |
| `DEMO_URL` | URL de produção pública fixa, incluindo `https://`, por exemplo `https://artex-demo-ruoji6.vercel.app` |

### Primeira implantação e nova tentativa

Após mesclar a configuração no branch padrão, abra **Actions → deploy-demo → Run workflow**, selecione o branch `main` e deixe a tag vazia ou preencha com a versão oficial mais recente atual (por exemplo, `v0.3.21`). O workflow aceita apenas a versão oficial mais recente já publicada que contenha os pacotes das cinco plataformas e o arquivo de verificação, e também consegue implantar versões oficiais históricas que ainda não incluíam este workflow. Não é necessário republicar uma Release nem mover tags existentes.

O workflow definirá o framework deste projeto dedicado de Demo como Next.js, Node como 22.x, o diretório raiz como vazio, o comando de instalação como `npm ci`, o comando de build como `npm run build`, garantirá `NEXT_PUBLIC_MOCK=1` no ambiente Production e, em seguida, vinculará o domínio especificado em `DEMO_URL`. Use um projeto independente; as implantações subsequentes continuarão mantendo essas configurações.

Após o sucesso, acesse o domínio de produção e verifique `tag`, `commit` e `mock: true` em `/demo-version.json`. Após confirmar o acesso, altere o link antigo da Demo no topo do README e na área de capturas de tela para o seu próprio domínio de produção.

A partir daí, basta publicar versões mais recentes pelo fluxo normal para atualizar a Demo automaticamente. Se a implantação da Demo falhar, os pacotes e imagens já publicados permanecem válidos e a Demo antiga normalmente continua em serviço; após corrigir as configurações, execute novamente apenas o `deploy-demo`, sem precisar republicar toda a Release. Quando duas versões são publicadas simultaneamente, as implantações são executadas em série, verificando o latest antes da construção e antes da entrada em produção, para evitar que uma construção desatualizada sobrescreva a versão mais recente.
Aqui o fluxo de publicação chama diretamente o job de implantação, porque uma Release criada com `GITHUB_TOKEN` não dispara outro workflow `release: published`. O `demo.yml` também escuta Releases publicadas manualmente pela interface web e, após as mesmas verificações de versão oficial, pacote de publicação completo e latest, realiza a implantação; já a nova tentativa manual executa `deploy-demo`.

---

## Instalação

> Depende do banco de dados **PostgreSQL**; a exploração requer configuração de **LLM** (`ANTHROPIC_API_KEY` ou `OPENAI_API_KEY`, também configurável na UI).

### Opção 1: Script de instalação com um clique (recomendado)

```bash
git clone https://github.com/RuoJi6/ARTEX.git
cd ARTEX
./install.sh
```

O script irá: detectar / instalar automaticamente o Docker → permitir que você escolha **① Tudo em Docker** ou **② Compilação e execução local**:

- **① Tudo em Docker**: informe uma senha do Postgres (pode pressionar Enter para gerar aleatória) → grava automaticamente o `.env` → `docker compose up -d`.
- **② Execução local**: escolha o banco de dados (conectar a um existente / iniciar um com Docker) → gera o `config.json` → compila com `go` um binário único com frontend embutido → inicia.

Após a instalação, abra **http://localhost:8787** (no primeiro acesso, defina a senha de administrador em `/setup`).

### Opção 2: Docker Compose (manual)

```bash
git clone https://github.com/RuoJi6/ARTEX.git
cd ARTEX
cp .env.example .env          # preencha POSTGRES_PASSWORD, opcionalmente ANTHROPIC_API_KEY
docker compose up -d          # baixa a imagem ruoji6/artex + postgres
# → http://localhost:8787
```

A imagem já inclui ferramentas comuns (ripgrep/curl/vim/npm/nmap…); `./skills` e `./data` são persistidos via bind mount.

No `.env`, o padrão é `ARTEX_IMAGE=ruoji6/artex` e `ARTEX_TAG=latest` para usar a imagem mais recente, podendo ser fixado em `v0.3.17` (endereço completo da imagem `ruoji6/artex:v0.3.17`). A imagem suporta `linux/amd64` e `linux/arm64`; o Docker seleciona automaticamente a arquitetura compatível com o host, então o Kali ARM64 não precisa ser compilado manualmente. Na primeira implantação, altere o `POSTGRES_PASSWORD`; para executar o serviço não é necessário configurar o Token de publicação do Docker Hub.

O MCP remoto pode ser configurado nas configurações do sistema como `http` (Streamable HTTP) ou `sse` (SSE legado).
Serviços SSE legados geralmente usam `GET /sse` para estabelecer o fluxo de eventos e, em seguida, recebem requisições JSON-RPC pelo
`/message?sessionId=...` retornado pelo serviço; na configuração, preencha a URL como `/sse` e o cabeçalho de requisição como
`Authorization=Bearer <token>`.

### Opção 3: Baixar binário pré-compilado (Releases)

Acesse [Releases](https://github.com/RuoJi6/ARTEX/releases) deste repositório e baixe o zip da plataforma correspondente; após descompactar, você obtém `artex` + `start.sh` (no Windows, `start.bat`) + `skills/` + `config.example.json`. Para Linux ARM64 (incluindo Kali ARM64), escolha `linux-arm64`; para x86_64, escolha `linux-amd64`:

```bash
cp config.example.json config.json   # preencha a conexão com o database
./start.sh                           # → http://localhost:8787
```

> Inicie com `start.sh` / `start.bat`, e não executando `./artex` diretamente. Ele é um script supervisor: após o programa encerrar, decide com base no código de saída se deve reiniciá-lo, e **a [atualização com um clique](#opção-1-atualização-com-um-clique-na-página-recomendado) na página depende dele para realizar a troca**. Ao executar `./artex` diretamente, após a atualização ele não será reiniciado.
> Execução em segundo plano: `nohup ./start.sh >artex.log 2>&1 &`.

### Opção 4: Compilar binário único a partir do código-fonte

```bash
# 1) Exportação estática do frontend
cd web && npm ci && npm run build:static && cd ..
# 2) Criar diretório de embutimento
mkdir -p server/webui/dist
# 3) Copiar para o diretório de embutimento
cp -r web/out/. server/webui/dist
# 4) Compilar (somente com -tags embedui o frontend é embutido)
CGO_ENABLED=0 go build -tags embedui -o artex ./cmd/artex
./start.sh
```

### Opção 5: Construir pacotes zip de Release multiplataforma

O `build.sh` primeiro compila e embute o frontend, depois usa o linker do Go para remover informações de depuração e compacta os arquivos de publicação em zip. O modo Release gera por padrão pacotes zip para Linux amd64/arm64, macOS amd64/arm64 e Windows amd64:

```bash
./build.sh --release
# artefatos: dist/artex-0.3.3-*.zip
```

Binários autoextraíveis UPX podem ser incompatíveis com alguns kernels Linux, ambientes de virtualização ou políticas de segurança, por isso não são habilitados por padrão. Use `ARTEX_TARGETS` para personalizar os alvos; ao confirmar que o ambiente de execução de destino é compatível, você pode passar explicitamente `--upx` para reduzir ainda mais o binário:

```bash
ARTEX_TARGETS=linux/amd64,windows/amd64 ./build.sh --release
./build.sh --target linux/amd64 --upx
```

---

## Backup e migração com um clique

No cartão **Backup e migração** em **Configurações do sistema → Sistema e conta**:

- **Baixar backup**: gera um único `artex-backup-<horário>.tar.zst`, salvo diretamente pelo navegador. Antes de exportar, é necessário pausar ou aguardar a conclusão de todas as tarefas em execução/na fila, para evitar inconsistências causadas por gravações de arquivos durante a exportação. O conteúdo inclui todas as tabelas de negócio do PostgreSQL (exportação em streaming fragmentado dentro da mesma transação de snapshot, consistente entre tabelas), o diretório de dados (workspaces de tarefas, sessões, evidências, pacotes de arquivamento de tarefas, certificados MITM CA, tráfego e seu snapshot de índice SQLite) e o diretório skills. Não inclui os logs de execução do sistema (`server_logs`) nem o `jwt.key`.
- **Restaurar a partir de backup**: na nova máquina, primeiro instale e inicie o ARTEX normalmente, faça login e envie o arquivo de backup. O servidor primeiro descompacta completamente e valida conforme a estrutura atual do banco de dados; após aprovação, reinicia; ao reiniciar, substitui os dados antes que qualquer componente os abra: o banco de dados é substituído integralmente em uma única transação (em caso de falha, os dados originais permanecem inalterados e o pacote de restauração é movido para `data/.restore-failed` para investigação), e o diretório de dados é substituído item a item; se a substituição de arquivos falhar, o processo encerra com código não zero e o script supervisor tenta novamente, até que toda a substituição seja concluída antes de iniciar o motor de negócio. O cartão exibe o resultado da última restauração.
- A restauração **sobrescreve todos os dados da instância atual** e reinicia, interrompendo as tarefas em execução; tarefas não concluídas no backup permanecerão pausadas após a restauração e precisarão ser retomadas manualmente, não continuando automaticamente a enviar requisições aos alvos na nova máquina. Senha de login, Basic Auth, LLM e outras configurações migram junto com o banco de dados; após a restauração, faça login com a senha da instância original.
- Skills com o mesmo nome já existentes na nova máquina mantêm a versão local (para evitar que backups antigos sobrescrevam skills internas mais recentes); os demais skills são instalados a partir do backup.
- Só é possível restaurar para uma versão do ARTEX **igual ou mais recente**; se o backup contiver tabelas ou colunas desconhecidas pela versão atual, a restauração será recusada. Caminhos antigos (como caminhos absolutos de pacotes de arquivamento de tarefas) são automaticamente reescritos para o novo diretório de dados.
- A restauração depende do `start.sh` / `start.bat` (no Docker, o ENTRYPOINT da imagem) para reiniciar o programa, assim como a atualização com um clique na página.
- Durante a restauração, é necessário reservar espaço temporário adicional no disco onde está o diretório de dados, aproximadamente do tamanho de um **pacote de backup não compactado** (texto do banco de dados e arquivos após descompactação); se houver um proxy reverso Nginx na frente, amplie o `client_max_body_size` para `/api/system/backup/` e desative o `proxy_request_buffering` conforme o exemplo de proxy reverso abaixo.

## Atualização e upgrade

> O upgrade apenas troca o programa, sem tocar nos dados: o volume de dados do Postgres `pgdata`, `./data` (jwt.key / SQLite etc.) e `./skills` são preservados. **A migração do banco de dados não precisa ser executada manualmente** — o `artex` reexecuta de forma idempotente o `schema.sql` a cada inicialização (incluindo `ADD COLUMN` / `CREATE INDEX IF NOT EXISTS`), ou seja, "reiniciar é migrar". Ainda assim, recomenda-se fazer backup de `./data` e do banco de dados antes do upgrade.

### Opção 1: Atualização com um clique na página (recomendado)
Na página **Configurações do Sistema** (barra lateral "Configurações do Sistema" → `/system/settings`), no cartão **Versão e Atualizações**, é possível verificar e instalar novas versões diretamente, sem precisar acessar o servidor.

O programa compilado neste repositório verifica atualizações fixamente a partir do Release oficial mais recente do GitHub em `RuoJi6/ARTEX`, ignorando rascunhos e versões pré-lançamento. O programa oficial antigo ainda aponta para o repositório do autor original, portanto a primeira troca exige a instalação manual do programa compilado neste repositório; a partir daí, basta publicar uma versão de três segmentos mais alta para atualizar pela página. Apenas enviar para a main ou criar uma tag Git sem publicar um Release não gera uma nova versão instalável online.

Após clicar em "Atualizar": baixa o pacote de release da plataforma atual → compara com o `SHA256SUMS` do Release → executa um teste rápido do novo binário com `-h` → armazena temporariamente como `artex.new` → o programa encerra, e o `start.sh` / `start.bat` o reinicia e conclui a substituição. A página aguarda automaticamente até que a nova versão esteja no ar e então atualiza.

- **Falhas não deixam um programa defeituoso**: se a verificação ou o teste rápido falhar, o arquivo temporário é descartado e a versão atual continua em execução; se a nova versão, após a substituição, falhar 3 vezes consecutivas ao iniciar, ela reverte automaticamente para `artex.old` (a versão que falhou é mantida como `artex.failed` para diagnóstico).
- **Reversão a qualquer momento**: a versão anterior é mantida como `artex.old`, e o cartão possui "Reverter para a versão anterior". Observe que a estrutura do banco de dados não reverte.
- **A atualização interrompe tarefas em execução** — atualizar significa reiniciar, então faça isso em momentos ociosos.
- **Compilações de desenvolvimento não recebem atualizações**: desabilitado quando o número de versão é `dev` ou quando `git describe` possui sufixo, para evitar que a versão oficial sobrescreva o binário de depuração local.
- **No Docker, apenas o programa é substituído, não a imagem**: as ferramentas da imagem, como playwright / nmap, não são atualizadas junto, e após reconstruir o contêiner com `docker compose up -d`, ele volta para a versão incluída na imagem. Para atualizar também a imagem, continue usando `docker compose pull artex && docker compose up -d artex`.
- **Proxy de atualização (opcional)** usa o mesmo método de "campo de endereço + salvar" das demais configurações de proxy. Preencha um proxy de atualização independente e salve, por exemplo `http://127.0.0.1:7897`; suporta `http://`, `https://`, `socks5://`, `socks5h://` e autenticação com usuário e senha. Limpar e salvar significa conexão direta, sem influência do proxy global ou das variáveis de ambiente `HTTP_PROXY` / `HTTPS_PROXY`. Após salvar, a verificação é refeita automaticamente; a verificação de versão, a verificação de checksum e o download do pacote de release usam a mesma saída. A atualização baixa apenas de domínios do GitHub e força HTTPS.
- O endereço do proxy é acessado pelo **servidor ARTEX**. O `127.0.0.1` dentro do Docker refere-se ao próprio contêiner; se o proxy estiver rodando no host, deve-se usar um endereço acessível pelo contêiner (no Docker Desktop, geralmente `http://host.docker.internal:7897`), e permitir que o contêiner acesse a porta do proxy.

### Mantenedores: publicar atualizações online via GitHub Actions

O fluxo de trabalho de publicação é `.github/workflows/release.yml`. O envio de uma tag oficial dispara a compilação; também é possível, em Actions → release → Run workflow, inserir uma tag existente para reexecutar uma publicação que falhou. A tag deve ser `vversão_principal.versão_secundária.versão_de_revisão`, por exemplo `v0.3.17` no exemplo abaixo; versões subsequentes devem ser superiores à versão que o usuário está executando.

```bash
git push origin main
git tag v0.3.17
git push origin v0.3.17
```

O fluxo de trabalho fixa o commit correspondente à tag, exporta o frontend com Node.js 22, compila os programas das cinco plataformas com o frontend embutido usando a versão do Go especificada em `go.mod`, e gera o ZIP e o `SHA256SUMS`. As imagens AMD64 e ARM64 são compiladas em runners nativos do GitHub, conectam-se a um PostgreSQL temporário para validar a inicialização do programa, a versão e o frontend embutido; após ambas as arquiteturas passarem, publica a tag de versão e o `latest` da imagem multiarquitetura. Após a publicação bem-sucedida da imagem, envia o ZIP completo e o arquivo de checksum, e por fim torna o Release público. A mesma versão já pública não pode ser sobrescrita; deve-se publicar uma nova tag.

Os mantenedores precisam configurar, em Settings → Secrets and variables → Actions deste repositório, a variável `ARTEX_DOCKER_IMAGE` (nome de usuário/nome da imagem no Docker Hub) e os Secrets `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` (com permissão de push de imagem). O pacote do programa é enviado pelo `GITHUB_TOKEN` nativo do GitHub, e a imagem é enviada ao Docker Hub com as credenciais acima. As credenciais são usadas apenas para login no fluxo de trabalho, não sendo gravadas no código-fonte ou na imagem. O endereço da imagem também é registrado em `.env.example` e nos valores padrão do Compose.

### Migrar uma implantação Docker existente para a imagem deste repositório

No diretório da implantação original, faça backup do `.env`, do arquivo Compose, de `data/` e dos dados do PostgreSQL, mantendo o volume do banco de dados original e a montagem de skills. Defina `ARTEX_IMAGE` no `.env` como o endereço da imagem deste repositório e `ARTEX_TAG` como a versão de destino; se o Compose antigo ainda fixar a imagem do autor original, crie o seguinte arquivo de override (se já existir um arquivo de override, mescle a configuração de image):

```yaml
# docker-compose.override.yml
services:
  artex:
    image: ${ARTEX_IMAGE}:${ARTEX_TAG:-latest}
```

Em seguida, atualize apenas o contêiner da aplicação:

```bash
docker compose pull artex
docker compose up -d --no-deps artex
curl --fail http://127.0.0.1:8787/api/health
docker compose logs --tail=50 artex
```

Continue usando o diretório da implantação original e o nome do projeto Compose, garantindo que `./data`, `./skills` e o volume de dados do PostgreSQL ainda apontem para os dados originais. Após a migração, o programa verifica atualizações online a partir de `RuoJi6/ARTEX`; posteriormente, é possível atualizar o programa pela página ou atualizar a imagem inteira com os comandos acima.

Na primeira migração de uma implantação Docker existente, extraia o novo ZIP ARM64 já verificado no host, faça backup do programa original e então substitua apenas o `/app/artex` no contêiner existente. Por exemplo, se o contêiner atual se chama `artex-artex-1`:

```bash
# Execute no diretório de download; primeiro verifique o ZIP baixado com SHA256SUMS e depois extraia.
sha256sum --ignore-missing --check SHA256SUMS
unzip artex-0.3.17-linux-arm64.zip
sudo docker stop artex-artex-1
sudo docker cp artex-artex-1:/app/artex ./artex-before-migration
sudo docker cp ./artex-0.3.17-linux-arm64/artex artex-artex-1:/app/artex
sudo docker start artex-artex-1
curl --fail http://127.0.0.1:8787/api/health
```

Isso preserva o banco de dados existente e as montagens de data e skills. Acesse a página de configurações do sistema para verificar a fonte de atualização e a versão. O programa substituído dentro do contêiner ainda pertence à camada gravável do contêiner; excluir ou reconstruir o contêiner perderá o resultado da substituição; quando for necessário reconstruir, deve-se usar uma imagem que contenha o programa deste repositório. A reversão do programa não reverte as migrações do banco de dados; faça backup do banco de dados e de data antes de atualizar.

### Método 2: script de atualização com um clique

```bash
cd ARTEX
./update.sh
```

O script primeiro executa opcionalmente `git pull` para obter o código mais recente, e então permite escolher **① Atualização Docker** ou **② Atualização por compilação local** (correspondente ao `install.sh`):

- **① Docker**: permite especificar a tag da imagem de destino (Enter mantém o `ARTEX_TAG` do `.env`, padrão `latest`) → `docker compose pull` → `docker compose up -d` (reiniciar com a nova imagem executa a migração automaticamente).
- **② Local**: reconstrói os artefatos estáticos do frontend → recompila `./artex` (após concluir, reinicie o processo para aplicar).

### Método 3: Docker Compose (manual)

```bash
cd ARTEX
git pull                       # Atualizar compose / scripts (opcional)
# Especificar versão: definir ARTEX_TAG=v0.3.17 no .env; se não definido, usa latest
docker compose pull artex
docker compose up -d artex     # Reiniciar com a nova imagem → migração automática do schema
docker image prune -f          # Limpar imagens antigas (opcional)
```

### Método 4: binário pré-compilado (Releases)

Acesse [Releases](https://github.com/RuoJi6/ARTEX/releases), baixe o zip da nova versão, pare o processo antigo e substitua `artex` e `skills/` (mantendo seu `config.json` e `data/`), e reinicie:

```bash
cp -r <diretório descompactado>/skills ./ && cp <diretório descompactado>/artex ./
./start.sh
```

### Método 5: Compilar a partir do código-fonte

```bash
git pull
cd web && npm ci && npm run build:static && cd ..
mkdir -p server/webui/dist
cp -r web/out/. server/webui/dist
CGO_ENABLED=0 go build -tags embedui -o artex ./cmd/artex
# Reinicie ./start.sh
```

---

## Configuração

**Banco de dados** (`config.json`, ou sobrescreva com a variável de ambiente `ARTEX_PG_DSN`):

```json
{
  "database": {
    "host": "127.0.0.1", "port": 5432,
    "user": "artex", "password": "yourpass",
    "dbname": "artex", "sslmode": "disable"
  }
}
```

**LLM**: `export ANTHROPIC_API_KEY=sk-...` (ou `OPENAI_API_KEY`), também pode ser preenchido na página "Configuração de LLM" da UI.
Opcional: `ARTEX_LLM_PROVIDER` / `ARTEX_LLM_MODEL` / `ARTEX_LLM_BASE_URL` / `ARTEX_LLM_PROXY`.

**HTTP User-Agent**: O WebFetch integrado (worker / planner / main / chat), o preenchimento automático de HTTP de ativos, a sondagem de conectividade de saída, as ferramentas HTTP personalizadas, o reprodutor de requisições, a auto-atualização do GitHub e os opcionais `harvest_static.py` / `spider_mpa.py` selecionam aleatoriamente, por padrão, a partir de 20 amostras de UA de navegadores, sem carregar o nome da ferramenta. O Go seleciona uma vez por requisição lógica, e redirecionamentos e novas tentativas de conexão direta após falha de proxy do WebFetch reutilizam o mesmo valor; os scripts Python selecionam uma vez por execução, mantendo consistência entre entrada, download e novas tentativas. A seleção aleatória permite repetição e não depende de serviços de IA. Através de `ARTEX_HTTP_USER_AGENT` é possível especificar um valor fixo; valores vazios ou inválidos usam a estratégia aleatória. Ao executar diretamente, exporte a variável de ambiente e reinicie o serviço; no Docker, configure no `.env` e recrie o contêiner. O `--user-agent VALUE` do Python, UAs explícitos em ferramentas personalizadas e no reprodutor têm prioridade, e valores explicitamente vazios ainda podem omitir este cabeçalho. O valor tem espaços no início e no fim removidos e aceita apenas ASCII imprimível. O registro de proxy preserva o UA