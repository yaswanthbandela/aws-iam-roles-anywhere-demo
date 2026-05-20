resource "aws_iam_role" "workload_role" {
  name = "${var.project_name}-${var.role_name}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "RolesAnywhereAssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "rolesanywhere.amazonaws.com"
        }
        Action = [
          "sts:AssumeRole",
          "sts:TagSession",
          "sts:SetSourceIdentity"
        ]
        Condition = {
          ArnEquals = {
            "aws:SourceArn" = aws_rolesanywhere_trust_anchor.main.arn
          }
        }
      }
    ]
  })

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "aws_iam_policy" "s3_access" {
  name        = "${var.project_name}-s3-isolated-policy"
  description = "IAM policy for S3 access restricted by environment prefixes"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ListBucketByEnvironmentPrefix"
        Effect = "Allow"
        Action = ["s3:ListBucket"]
        Resource = [
          aws_s3_bucket.demo_bucket.arn
        ]
        Condition = {
          StringLike = {
            "s3:prefix" = [
              "${var.environment}/activity-inline/*",
              "${var.environment}/activity-inline",
              "${var.environment}/db-backups/*",
              "${var.environment}/db-backups"
            ]
          }
        }
      },
      {
        Sid    = "ObjectAccessByEnvironmentPrefix"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = [
          "${aws_s3_bucket.demo_bucket.arn}/${var.environment}/activity-inline/*",
          "${aws_s3_bucket.demo_bucket.arn}/${var.environment}/db-backups/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "s3_attach" {
  role       = aws_iam_role.workload_role.name
  policy_arn = aws_iam_policy.s3_access.arn
}
