resource "random_id" "bucket_suffix" {
  byte_length = 6
}

resource "aws_s3_bucket" "demo_bucket" {
  bucket        = "${var.project_name}-${random_id.bucket_suffix.hex}"
  force_destroy = true

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "aws_s3_bucket_public_access_block" "demo_bucket_block" {
  bucket = aws_s3_bucket.demo_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "demo_bucket_encryption" {
  bucket = aws_s3_bucket.demo_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Pre-creating environment prefixes to demonstrate prefix-based directory separation
resource "aws_s3_object" "dev_activity" {
  bucket = aws_s3_bucket.demo_bucket.id
  key    = "dev/activity-inline/"
}

resource "aws_s3_object" "prod_activity" {
  bucket = aws_s3_bucket.demo_bucket.id
  key    = "prod/activity-inline/"
}

resource "aws_s3_object" "dev_backups" {
  bucket = aws_s3_bucket.demo_bucket.id
  key    = "dev/db-backups/"
}

resource "aws_s3_object" "prod_backups" {
  bucket = aws_s3_bucket.demo_bucket.id
  key    = "prod/db-backups/"
}
