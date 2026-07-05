# Amazon S3 Vectors: pay-as-you-go vector store, no idle OCU floor (unlike OpenSearch Serverless).
# Requires terraform-provider-aws >= 6.27.0.

resource "aws_s3vectors_vector_bucket" "kb_vectors" {
  vector_bucket_name = "${var.project_name}-vectors"
}

resource "aws_s3vectors_index" "kb_vectors" {
  vector_bucket_name = aws_s3vectors_vector_bucket.kb_vectors.vector_bucket_name
  index_name         = "${var.project_name}-index"
  data_type          = "float32"
  dimension          = 1024 # matches Titan Embed Text v2 default output dimension
  distance_metric    = "cosine"
}
