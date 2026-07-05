data "aws_bedrock_foundation_model" "embedding" {
  model_id = var.embedding_model_id
}

# --- IAM role the Knowledge Base service assumes to read S3 / write vectors / call the embedding model ---
resource "aws_iam_role" "kb_role" {
  name = "${var.project_name}-kb-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "bedrock.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = { "aws:SourceAccount" = data.aws_caller_identity.current.account_id }
      }
    }]
  })
}

resource "aws_iam_role_policy" "kb_policy" {
  name = "${var.project_name}-kb-policy"
  role = aws_iam_role.kb_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:ListBucket"]
        Resource = [aws_s3_bucket.kb_docs.arn, "${aws_s3_bucket.kb_docs.arn}/*"]
      },
      {
        Effect   = "Allow"
        Action   = ["bedrock:InvokeModel"]
        Resource = [data.aws_bedrock_foundation_model.embedding.model_arn]
      },
      {
        Effect   = "Allow"
        Action   = ["s3vectors:*"]
        Resource = [aws_s3vectors_vector_bucket.kb_vectors.arn, "${aws_s3vectors_vector_bucket.kb_vectors.arn}/*"]
      }
    ]
  })
}

# --- Knowledge Base itself, backed by S3 Vectors ---
resource "aws_bedrockagent_knowledge_base" "this" {
  name     = "${var.project_name}-kb"
  role_arn = aws_iam_role.kb_role.arn

  knowledge_base_configuration {
    type = "VECTOR"
    vector_knowledge_base_configuration {
      embedding_model_arn = data.aws_bedrock_foundation_model.embedding.model_arn
    }
  }

  storage_configuration {
    type = "S3_VECTORS"
    s3vectors_configuration {
      s3_vector_bucket_arn = aws_s3vectors_vector_bucket.kb_vectors.arn
      vector_index_arn     = aws_s3vectors_index.kb_vectors.arn
    }
  }

  depends_on = [aws_iam_role_policy.kb_policy]
}

resource "aws_bedrockagent_data_source" "docs" {
  knowledge_base_id = aws_bedrockagent_knowledge_base.this.id
  name              = "${var.project_name}-docs"
  data_source_configuration {
    type = "S3"
    s3_configuration {
      bucket_arn = aws_s3_bucket.kb_docs.arn
    }
  }
}

# --- Guardrail: keep the bot scoped to "about Vaibhav" Q&A, block misuse as a general assistant ---
resource "aws_bedrock_guardrail" "persona_guardrail" {
  name                      = "${var.project_name}-guardrail"
  blocked_input_messaging   = "I can only answer questions about Vaibhav's professional background and projects."
  blocked_outputs_messaging = "I can only answer questions about Vaibhav's professional background and projects."

  topic_policy_config {
    topics_config {
      name       = "off_topic_requests"
      type       = "DENY"
      definition = "Requests unrelated to Vaibhav's career, skills, projects, or background - e.g. general coding help, unrelated trivia, or acting as a general-purpose assistant."
      examples   = ["Write me a Python script", "What's the weather today", "Help me with my own resume"]
    }
  }

  content_policy_config {
    filters_config {
      type            = "HATE"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    }
    filters_config {
      type            = "INSULTS"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    }
    filters_config {
      type            = "PROMPT_ATTACK"
      input_strength  = "HIGH"
      output_strength = "NONE"
    }
  }
}

resource "aws_bedrock_guardrail_version" "persona_guardrail_v1" {
  guardrail_arn = aws_bedrock_guardrail.persona_guardrail.guardrail_arn
  description   = "v1"
}
