# Bucket holding the raw knowledge-base source docs (markdown/txt about Vaibhav)
resource "aws_s3_bucket" "kb_docs" {
  bucket = "${var.project_name}-kb-docs-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_public_access_block" "kb_docs" {
  bucket                  = aws_s3_bucket.kb_docs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "kb_docs" {
  bucket = aws_s3_bucket.kb_docs.id
  versioning_configuration { status = "Enabled" }
}

# Upload every file in ../knowledge_base as a KB data source object
resource "aws_s3_object" "kb_files" {
  for_each     = fileset("${path.module}/../knowledge_base", "*.md")
  bucket       = aws_s3_bucket.kb_docs.id
  key          = each.value
  source       = "${path.module}/../knowledge_base/${each.value}"
  etag         = filemd5("${path.module}/../knowledge_base/${each.value}")
  content_type = "text/markdown"
}

# Bucket for the static frontend (text box UI), served via CloudFront OAC
resource "aws_s3_bucket" "frontend" {
  bucket = "${var.project_name}-frontend-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_public_access_block" "frontend" {
  bucket                  = aws_s3_bucket.frontend.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

data "aws_caller_identity" "current" {}
