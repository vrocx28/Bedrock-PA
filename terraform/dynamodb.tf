# Free-tier DynamoDB table used for simple per-IP rate limiting (sliding window counter)
resource "aws_dynamodb_table" "rate_limit" {
  name         = "${var.project_name}-rate-limit"
  billing_mode = "PROVISIONED"
  read_capacity  = 5   # well within Always-Free 25 RCU
  write_capacity = 5   # well within Always-Free 25 WCU
  hash_key     = "client_key"

  attribute {
    name = "client_key"
    type = "S"
  }

  ttl {
    attribute_name = "expires_at"
    enabled        = true
  }
}
