# Ask Vaibhav

A portfolio RAG chatbot: ask it questions about my professional background,
skills, and projects, and it answers using AWS Bedrock grounded on my own
knowledge base — no hallucinated resume claims.

**Why this project:** it's a working demonstration of both AI infrastructure
(Bedrock Knowledge Bases, RAG, guardrails) and traditional DevOps practice
(Terraform IaC, CI/CD, cost-aware architecture) in one small, self-contained
system.

## Architecture

```
User → CloudFront → S3 (static frontend: text box)
                          │
                          ▼ fetch()
                  Lambda Function URL
                          │
                    FastAPI (Mangum)
                          │
              Bedrock RetrieveAndGenerate
               │                    │
      Knowledge Base          Guardrail (persona scope)
               │
        S3 Vectors index  ◄── embeddings ── Titan Embed v2
               ▲
        S3 (knowledge_base/*.md)

DynamoDB: per-IP rate limiting
AWS Budgets + SNS: cost alarm → email
```

## Cost design

The one deliberate choice here: **S3 Vectors instead of OpenSearch Serverless**
as the Bedrock Knowledge Base vector store. OpenSearch Serverless has a hard
minimum of 4 OCUs (~$700/month) just for the collection to exist, even at
zero traffic — a bad fit for a portfolio project that sits idle most of the
time. S3 Vectors (GA Dec 2025) is pay-as-you-go with no idle floor.

Everything else is mapped to AWS free tier:

| Component | Tier |
|---|---|
| Lambda | 1M requests + 400K GB-seconds/month, Always Free |
| Lambda Function URL | free (no API Gateway needed) |
| CloudFront | 1TB transfer + 10M requests/month, Always Free |
| DynamoDB | 25GB + 25 RCU/WCU, Always Free |
| S3 | 5GB / 20K GET / 2K PUT, 12-month free tier |
| S3 Vectors | pay-per-use, no floor |
| Bedrock (Titan embeddings + Claude Haiku generation) | **no free tier** — but cents/month at low query volume |

An `aws_budgets_budget` resource alarms at 80%/100% of a configurable monthly
cap (default $5) so a scraper hitting your public demo link can't run away
with your bill while you're asleep. The Lambda-level rate limiter (5 req/min
per IP, backed by DynamoDB) is the first line of defense before it gets that far.

## Setup

1. **Fill in your real knowledge base.** Replace the placeholder content in
   `knowledge_base/*.md` with your actual experience, projects, and FAQs.
   Keep each file focused on one topic — Bedrock chunks per-file, and tighter
   topical chunks retrieve better than one giant resume dump.

2. **Deploy infrastructure:**
   ```bash
   cd terraform
   terraform init
   terraform apply -var="alert_email=you@example.com"
   ```
   Note the outputs: `lambda_function_url`, `cloudfront_domain`.

3. **Sync the knowledge base into Bedrock** (first sync must be triggered
   manually — Terraform creates the data source but doesn't auto-ingest):
   ```bash
   aws bedrock-agent start-ingestion-job \
     --knowledge-base-id $(terraform output -raw knowledge_base_id) \
     --data-source-id <data-source-id-from-console-or-cli>
   ```

4. **Point the frontend at your backend.** Edit `frontend/script.js`,
   replacing `API_URL` with the `lambda_function_url` output. Then either
   `aws s3 sync frontend/ s3://$(terraform output -raw frontend_bucket)`
   manually, or push to `main` and let the GitHub Actions workflow do it.

5. **Set GitHub Actions secrets** (if using CI/CD): `AWS_DEPLOY_ROLE_ARN`
   (an OIDC-federated IAM role, no long-lived keys) and `ALERT_EMAIL`.

## Known gotchas

- **boto3 version in Lambda.** The Lambda Python 3.12 runtime ships a bundled
  boto3/botocore that can lag behind brand-new Bedrock APIs. If
  `retrieve_and_generate` errors with an unrecognized operation, vendor a
  newer boto3 into the deployment package or attach a Lambda Layer.
- **`aws_s3vectors_*` and `S3_VECTORS` storage type** need
  `terraform-provider-aws >= 6.27.0` — this support merged in very recently
  (Dec 2025), pin your provider version.
- **First `terraform apply`** creates the Lambda Function URL with
  `allowed_origin = "*"` by default (chicken-and-egg: you don't know the
  CloudFront domain yet). After the first apply, re-run with
  `-var="allowed_origin=https://<your-cloudfront-domain>"` to lock it down.
- Bedrock Knowledge Bases are region-limited for certain models — `us-east-1`
  or `us-west-2` are safest bets for Titan + Claude Haiku availability.

## Next steps / stretch goals

- Modularize the Terraform into reusable modules (kb, lambda, frontend) —
  straightforward but skipped here to keep the scaffold easy to read end-to-end.
- Swap the fixed-window rate limiter for a proper sliding-window/token-bucket.
- Add a small "sources" footer to answers (which doc a claim came from) using
  the `citations` field Bedrock returns alongside the generated text.
- Migrate to Aurora Serverless v2 + pgvector if you ever outgrow S3 Vectors'
  latency profile for a high-QPS use case (unlikely for this project, but
  worth knowing as an escalation path — Aurora Serverless v2 + pgvector
  is also ~$30-50/month if you ever want a mid-tier alternative to compare).
