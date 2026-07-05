variable "aws_region" {
  description = "AWS region to deploy into. us-east-1 or us-west-2 recommended for Bedrock model availability."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefix used for naming resources"
  type        = string
  default     = "ask-vaibhav"
}

variable "embedding_model_id" {
  type    = string
  default = "amazon.titan-embed-text-v2:0"
}

variable "generation_model_id" {
  description = "Bedrock model used for RetrieveAndGenerate. Haiku is cheap and plenty for short Q&A."
  type        = string
  default     = "anthropic.claude-3-5-haiku-20241022-v1:0"
}

variable "budget_limit_usd" {
  description = "Monthly budget alarm threshold in USD"
  type        = number
  default     = 5
}

variable "alert_email" {
  description = "Email address for budget + error alarms"
  type        = string
}

variable "allowed_origin" {
  description = "Frontend origin allowed to call the Lambda Function URL (set after CloudFront is created, or * for first apply)"
  type        = string
  default     = "*"
}
