data "aws_caller_identity" "current" {}

# Application log bucket, configured the way you would want every bucket to be.
resource "aws_s3_bucket" "logs" {
  #checkov:skip=CKV_AWS_18:Access logging for the log bucket itself would need another bucket; out of scope for the lab
  #checkov:skip=CKV_AWS_144:Cross-region replication is a resilience control, not needed in a sandbox
  #checkov:skip=CKV_AWS_145:Lab uses SSE-S3 to avoid KMS costs; use a customer managed KMS key in production
  #checkov:skip=CKV2_AWS_62:Event notifications are not needed for this bucket
  bucket        = "aws-iac-lab-logs-${data.aws_caller_identity.current.account_id}"
  force_destroy = true # lets the lab clean up easily; never do this for real log buckets
}

resource "aws_s3_bucket_versioning" "logs" {
  bucket = aws_s3_bucket.logs.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Trivy exception: Lab uses SSE-S3 to avoid KMS costs; use a customer managed KMS key in production
#trivy:ignore:AVD-AWS-0132
resource "aws_s3_bucket_server_side_encryption_configuration" "logs" {
  bucket = aws_s3_bucket.logs.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "logs" {
  bucket                  = aws_s3_bucket.logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "logs" {
  bucket = aws_s3_bucket.logs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource  = [aws_s3_bucket.logs.arn, "${aws_s3_bucket.logs.arn}/*"]
      Condition = { Bool = { "aws:SecureTransport" = "false" } }
    }]
  })
  depends_on = [aws_s3_bucket_public_access_block.logs]
}

resource "aws_s3_bucket_lifecycle_configuration" "logs" {
  bucket = aws_s3_bucket.logs.id
  rule {
    id     = "expire-old-logs"
    status = "Enabled"
    filter {}
    expiration {
      days = 30
    }
    noncurrent_version_expiration {
      noncurrent_days = 7
    }
    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}
