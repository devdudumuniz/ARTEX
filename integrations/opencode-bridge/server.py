#!/usr/bin/env python3
"""
OpenCode CLI → OpenAI-compatible API Bridge for ARTEX

Permite que o ARTEX consuma os modelos gratuitos do OpenCode
através de seu provedor OpenAI-compatível existente.

Modelos gratuitos disponíveis no OpenCode:
  - opencode/nemotron-3.5-super-vl-free
  - opencode/deepseek-v4.1-flash-free
  - opencode/flint-40b-free
  - opencode/gemini-3.5-flash-lite
  - opencode/hy4-flash-free
  - opencode/iceman-free
  - opencode/mimo-v2.6-flash-free
  - opencode/tidepool-alpha-free
  - opencode/beam-free

Uso:
  python3 server.py --port 11434

Configuração no ARTEX (web interface ou DB):
  Provider: openai
  Base URL: http://localhost:11434/v1
  API Key:  (qualquer valor, não usado)
  Model:    opencode/nemotron-3.5-super-vl-free
"""

import argparse
import json
import os
import subprocess
import sys
import time
import uuid
from typing import Any, Dict, List, Optional

from fastapi import FastAPI, HTTPException
from fastapi.responses import StreamingResponse
from pydantic import BaseModel
import uvicorn

app = FastAPI(title="OpenCode CLI Bridge", version="1.0.0")

# Mapeamento de modelos OpenCode gratuitos
OPENCODE_FREE_MODELS = {
    "nemotron-3.5-super-vl-free": "opencode/nemotron-3.5-super-vl-free",
    "deepseek-v4.1-flash-free": "opencode/deepseek-v4.1-flash-free",
    "flint-40b-free": "opencode/flint-40b-free",
    "gemini-3.5-flash-lite": "opencode/gemini-3.5-flash-lite",
    "hy4-flash-free": "opencode/hy4-flash-free",
    "iceman-free": "opencode/iceman-free",
    "mimo-v2.6-flash-free": "opencode/mimo-v2.6-flash-free",
    "tidepool-alpha-free": "opencode/tidepool-alpha-free",
    "beam-free": "opencode/beam-free",
}


class ChatMessage(BaseModel):
    role: str
    content: str


class ChatCompletionRequest(BaseModel):
    model: str
    messages: List[ChatMessage]
    temperature: Optional[float] = 0.7
    max_tokens: Optional[int] = None
    stream: Optional[bool] = False
    top_p: Optional[float] = None
    frequency_penalty: Optional[float] = None
    presence_penalty: Optional[float] = None


def resolve_opencode_model(model: str) -> str:
    """Resolve um apelido de modelo para o nome completo do OpenCode."""
    if model in OPENCODE_FREE_MODELS:
        return OPENCODE_FREE_MODELS[model]
    if model.startswith("opencode/"):
        return model
    # Se não for um nome completo, tenta como apelido
    return f"opencode/{model}"


def call_opencode_cli(
    model: str,
    messages: List[ChatMessage],
    temperature: float = 0.7,
    max_tokens: Optional[int] = None,
) -> str:
    """
    Chama o `opencode run` CLI com o modelo especificado e retorna a resposta.
    """
    opencode_model = resolve_opencode_model(model)

    # Constrói o prompt a partir das mensagens
    prompt_parts = []
    for msg in messages:
        role = msg.role.upper()
        content = msg.content
        if role == "SYSTEM":
            prompt_parts.append(f"[System]: {content}")
        elif role == "USER":
            prompt_parts.append(f"[User]: {content}")
        elif role == "ASSISTANT":
            prompt_parts.append(f"[Assistant]: {content}")
        else:
            prompt_parts.append(f"[{role}]: {content}")

    prompt = "\n\n".join(prompt_parts)
    prompt += "\n\n[Assistant]:"

    # Monta o comando opencode run
    cmd = [
        "opencode",
        "run",
        "-m",
        opencode_model,
        prompt,
    ]

    if max_tokens:
        cmd.extend(["--max-tokens", str(max_tokens)])

    try:
        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=300,
        )

        if result.returncode != 0:
            raise HTTPException(
                status_code=500,
                detail=f"OpenCode CLI falhou (código {result.returncode}): {result.stderr}",
            )

        return result.stdout.strip()

    except subprocess.TimeoutExpired:
        raise HTTPException(
            status_code=504,
            detail="OpenCode CLI excedeu o tempo limite (300s)",
        )
    except FileNotFoundError:
        raise HTTPException(
            status_code=500,
            detail="OpenCode CLI não encontrado. Instale em https://opencode.ai",
        )


@app.get("/v1/models")
async def list_models():
    """Lista modelos disponíveis (formato OpenAI-compatível)."""
    model_list = []
    for alias, full_name in OPENCODE_FREE_MODELS.items():
        model_list.append({
            "id": full_name,
            "object": "model",
            "created": int(time.time()),
            "owned_by": "opencode",
        })
    # Também aceita nomes completos opencode/*
    for full_name in OPENCODE_FREE_MODELS.values():
        model_list.append({
            "id": full_name,
            "object": "model",
            "created": int(time.time()),
            "owned_by": "opencode",
        })
    return {"object": "list", "data": model_list}


@app.post("/v1/chat/completions")
async def chat_completions(request: ChatCompletionRequest):
    """Endpoint compatível com OpenAI Chat Completions."""
    try:
        content = call_opencode_cli(
            model=request.model,
            messages=request.messages,
            temperature=request.temperature,
            max_tokens=request.max_tokens,
        )

        return {
            "id": f"chatcmpl-{uuid.uuid4().hex[:24]}",
            "object": "chat.completion",
            "created": int(time.time()),
            "model": request.model,
            "choices": [
                {
                    "index": 0,
                    "message": {
                        "role": "assistant",
                        "content": content,
                    },
                    "finish_reason": "stop",
                }
            ],
            "usage": {
                "prompt_tokens": -1,
                "completion_tokens": -1,
                "total_tokens": -1,
            },
        }
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


def main():
    parser = argparse.ArgumentParser(description="OpenCode CLI → OpenAI Bridge")
    parser.add_argument("--host", default="0.0.0.0", help="Host para escutar")
    parser.add_argument("--port", type=int, default=11434, help="Porta para escutar")
    args = parser.parse_args()

    print(f"OpenCode CLI Bridge iniciado em http://{args.host}:{args.port}")
    print(f"Modelos disponíveis: {', '.join(OPENCODE_FREE_MODELS.keys())}")
    print()
    print("Configuração ARTEX:")
    print("  Provider: openai")
    print("  Base URL: http://localhost:11434/v1")
    print("  API Key:  (qualquer valor)")
    print("  Model:    opencode/nemotron-3.5-super-vl-free")
    print()

    uvicorn.run(app, host=args.host, port=args.port)


if __name__ == "__main__":
    main()