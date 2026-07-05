output "lambda_function_url" {
  value = aws_lambda_function_url.backend_url.function_url
}

output "cloudfront_domain" {
  value = aws_cloudfront_distribution.frontend.domain_name
}

output "knowledge_base_id" {
  value = aws_bedrockagent_knowledge_base.this.id
}

output "kb_docs_bucket" {
  value = aws_s3_bucket.kb_docs.bucket
}

output "frontend_bucket" {
  value = aws_s3_bucket.frontend.bucket
}
