# OpenCode CLI → ARTEX Bridge

Integração para consumir modelos gratuitos do OpenCode através do CLI (`opencode run`).

## Modelos Gratuitos Disponíveis

| Apelido | Nome Completo |
|---------|--------------|
| nemotron-3.5-super-vl-free | opencode/nemotron-3.5-super-vl-free |
| deepseek-v4.1-flash-free | opencode/deepseek-v4.1-flash-free |
| flint-40b-free | opencode/flint-40b-free |
| gemini-3.5-flash-lite | opencode/gemini-3.5-flash-lite |
| hy4-flash-free | opencode/hy4-flash-free |
| iceman-free | opencode/iceman-free |
| mimo-v2.6-flash-free | opencode/mimo-v2.6-flash-free |
| tidepool-alpha-free | opencode/tidepool-alpha-free |
| beam-free | opencode/beam-free |

## Como Testar (CLI Direto)

```bash
# Testar modelo Nemotron
opencode run -m opencode/nemotron-3.5-super-vl-free "Hello, respond with just OK"
# Output: OK

# Testar modelo DeepSeek
opencode run -m opencode/deepseek-v4.1-flash-free "Translate to Portuguese: hello"
# Output: olá
```

## Integração no ARTEX

### Opção 1: Perfil LLM via Banco de Dados

Adicione um novo perfil no banco de dados `artex_lab` com as seguintes configurações:

```sql
-- Inserir novo perfil LLM (via psql ou admin interface)
INSERT INTO llm_profiles (name, model, format, api_key, base_url, provider, is_default)
VALUES (
    'opencode-nemotron',
    'opencode/nemotron-3.5-super-vl-free',
    'openai',
    'sk-opencode-test',  -- qualquer valor (não usado pelo bridge)
    'http://localhost:11434/v1',  -- URL do bridge
    'openai',
    false
);
```

### Opção 2: Variáveis de Ambiente

```bash
export ARTEX_LLM_PROVIDER=openai
export ARTEX_LLM_MODEL=opencode/nemotron-3.5-super-vl-free
export ARTEX_LLM_BASE_URL=http://localhost:11434/v1
export ARTEX_LLM_API_KEY=sk-opencode-test  # qualquer valor
```

### Opção 3: Interface Web

No painel de administração do ARTEX:
1. Acesse Configurações → LLM Profiles
2. Clique em "Adicionar Perfil"
3. Preencha:
   - **Nome**: opencode-nemotron
   - **Modelo**: opencode/nemotron-3.5-super-vl-free
   - **Provedor**: openai
   - **URL Base**: http://localhost:11434/v1
   - **API Key**: sk-opencode-test
   - **Ativo**: false (ou true se estiver rodando o bridge)

## Como Rodar o Bridge Server

```bash
# Entrar no diretório de integrações
cd /srv/projects/dm-hub/apps/dm-security/ARTEX/integrations/opencode-bridge

# Rodar o servidor (requer Python3 com fastapi/uvicorn)
# Se não tiver as bibliotecas, instale via seu gerenciador de pacotes
python3 server.py --port 11434

# Ou usando o script de start
./start.sh --port 11434
```

## Arquitetura

```
ARTEX LLM Provider (OpenAI format)
        ↓ HTTP POST /v1/chat/completions
OpenCode CLI Bridge (Python FastAPI)
        ↓ subprocess.run(["opencode", "run", "-m", "model", "prompt"])
        opencode CLI (executa o modelo gratuito)
        ↓ resposta do modelo
        ↑ resposta formatada em JSON
        ↑ retorna para ARTEX
```

## Segurança

- A API Key informada no ARTEX é **não usada** pelo bridge (os modelos são gratuitos)
- O bridge apenas encaminha a requisição para o `opencode run` CLI
- Em produção, restrinja o acesso ao bridge via localhost ou VPN
- O bridge roda apenas em ambiente de desenvolvimento/teste

## Limitações

- Cada chamada `opencode run` tem timeout padrão (300s)
- Concorrência limitada pelo CLI do OpenCode
- Não suporta entrada de imagem (text-only)
- Modelos podem ter limites de taxa diferentes dos modelos pagos