import os
import logging

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from mangum import Mangum
from pydantic import BaseModel, constr

from app.rag import ask
from app.rate_limit import is_rate_limited

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

ALLOWED_ORIGIN = os.environ.get("ALLOWED_ORIGIN", "*")

app = FastAPI(title="Ask Vaibhav")

app.add_middleware(
    CORSMiddleware,
    allow_origins=[ALLOWED_ORIGIN],
    allow_methods=["POST"],
    allow_headers=["*"],
)


class Question(BaseModel):
    question: constr(min_length=1, max_length=500)


class Answer(BaseModel):
    answer: str


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/ask", response_model=Answer)
def ask_question(payload: Question, request: Request):
    client_key = request.headers.get("x-forwarded-for", request.client.host if request.client else "unknown")

    if is_rate_limited(client_key):
        raise HTTPException(status_code=429, detail="Too many questions — try again in a minute.")

    try:
        answer_text = ask(payload.question)
    except Exception:
        logger.exception("Bedrock call failed")
        raise HTTPException(status_code=502, detail="Couldn't reach the knowledge base right now.")

    return Answer(answer=answer_text)


# Lambda entrypoint (Function URL invokes this via Mangum's ASGI adapter)
handler = Mangum(app)
