import os
import secrets
from typing import Literal

import httpx
from dotenv import load_dotenv
from fastapi import Depends, FastAPI, Header, HTTPException
from pydantic import BaseModel, Field

load_dotenv()

OLLAMA_URL = os.getenv("OLLAMA_URL", "http://127.0.0.1:11434")
OLLAMA_MODEL = os.getenv("OLLAMA_MODEL", "qwen3.5:4b")
JARVIS_API_TOKEN = os.getenv("JARVIS_API_TOKEN", "")

app = FastAPI(title="JARVIS Local Gateway", version="1.0.0")


class Message(BaseModel):
    role: Literal["system", "user", "assistant"]
    content: str = Field(min_length=1, max_length=20000)


class ChatRequest(BaseModel):
    model: str = "qwen3.5:4b"
    messages: list[Message] = Field(min_length=1, max_length=40)
    temperature: float = Field(default=0.7, ge=0, le=2)


def verify_token(authorization: str | None = Header(default=None)):
    if not JARVIS_API_TOKEN:
        raise HTTPException(status_code=503, detail="Gateway token is not configured.")
    expected = f"Bearer {JARVIS_API_TOKEN}"
    if not authorization or not secrets.compare_digest(authorization, expected):
        raise HTTPException(status_code=401, detail="Unauthorized")
    return True


@app.get("/health")
def health():
    return {"status": "ok", "engine": "local", "model": OLLAMA_MODEL}


@app.post("/v1/chat/completions")
async def chat(body: ChatRequest, _=Depends(verify_token)):
    payload = {
        "model": OLLAMA_MODEL,
        "messages": [m.model_dump() for m in body.messages],
        "stream": False,
        "options": {"temperature": body.temperature},
    }
    try:
        async with httpx.AsyncClient(timeout=httpx.Timeout(180.0, connect=5.0)) as client:
            response = await client.post(f"{OLLAMA_URL.rstrip('/')}/api/chat", json=payload)
            response.raise_for_status()
            result = response.json()
    except httpx.ConnectError:
        raise HTTPException(status_code=503, detail="Ollama is not running on this PC.")
    except httpx.TimeoutException:
        raise HTTPException(status_code=504, detail="Local model timed out.")
    except httpx.HTTPStatusError as exc:
        raise HTTPException(status_code=502, detail=f"Ollama returned HTTP {exc.response.status_code}.")

    return {
        "id": "jarvis-local",
        "object": "chat.completion",
        "choices": [{"index": 0, "message": {"role": "assistant", "content": result.get("message", {}).get("content", "")}, "finish_reason": "stop"}],
    }
