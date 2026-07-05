"""
Thin wrapper around Bedrock's RetrieveAndGenerate API.
"""
import os
import boto3

KNOWLEDGE_BASE_ID = os.environ["KNOWLEDGE_BASE_ID"]
GENERATION_MODEL_ID = os.environ["GENERATION_MODEL_ID"]
GUARDRAIL_ID = os.environ.get("GUARDRAIL_ID")
GUARDRAIL_VERSION = os.environ.get("GUARDRAIL_VERSION")
AWS_REGION = os.environ.get("AWS_REGION", "us-east-1")

_bedrock_agent_runtime = boto3.client("bedrock-agent-runtime", region_name=AWS_REGION)

SYSTEM_PERSONA = (
    "You are an assistant that answers questions about Vaibhav's professional "
    "background, skills, and projects, using only the retrieved context. "
    "If the answer isn't in the retrieved context, say you don't have that "
    "information rather than guessing. Keep answers concise (2-4 sentences) "
    "and speak about Vaibhav in the third person."
)

MODEL_ARN_TEMPLATE = "arn:aws:bedrock:{region}::foundation-model/{model_id}"


def ask(question: str) -> str:
    model_arn = MODEL_ARN_TEMPLATE.format(region=AWS_REGION, model_id=GENERATION_MODEL_ID)

    generation_config = {
        "inferenceConfig": {"textInferenceConfig": {"maxTokens": 300, "temperature": 0.3}},
        "promptTemplate": {
            "textPromptTemplate": (
                f"{SYSTEM_PERSONA}\n\n"
                "Context:\n$search_results$\n\n"
                "Question: $query$\n\nAnswer:"
            )
        },
    }
    if GUARDRAIL_ID:
        generation_config["guardrailConfiguration"] = {
            "guardrailId": GUARDRAIL_ID,
            "guardrailVersion": GUARDRAIL_VERSION,
        }

    response = _bedrock_agent_runtime.retrieve_and_generate(
        input={"text": question},
        retrieveAndGenerateConfiguration={
            "type": "KNOWLEDGE_BASE",
            "knowledgeBaseConfiguration": {
                "knowledgeBaseId": KNOWLEDGE_BASE_ID,
                "modelArn": model_arn,
                "generationConfiguration": generation_config,
                "retrievalConfiguration": {
                    "vectorSearchConfiguration": {"numberOfResults": 4}
                },
            },
        },
    )
    return response["output"]["text"]
