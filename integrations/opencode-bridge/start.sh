#!/bin/bash
# OpenCode CLI Bridge - Inicia o servidor bridge para ARTEX
# Uso: ./start.sh [--port PORT] [--host HOST]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Verifica se OpenCode CLI está instalado
if ! command -v opencode >/dev/null 2>&1; then
    echo "ERRO: OpenCode CLI não encontrado. Instale em https://opencode.ai"
    exit 1
fi

# Verifica dependências Python
if ! python3 -c "import fastapi, uvicorn, pydantic" 2>/dev/null; then
    echo "Instalando dependências Python..."
    pip3 install -r requirements.txt
fi

# Porta padrão
PORT=${PORT:-11434}
HOST=${HOST:-0.0.0.0}

echo "=== OpenCode CLI Bridge ==="
echo "Iniciando servidor em http://$HOST:$PORT"
echo ""
echo "Configuração ARTEX:"
echo "  Provider: openai"
echo "  Base URL: http://localhost:$PORT/v1"
echo "  API Key:  (qualquer valor)"
echo "  Model:    opencode/nemotron-3.5-super-vl-free"
echo ""

python3 server.py --host "$HOST" --port "$PORT"