resource "aws_rolesanywhere_trust_anchor" "main" {
  name    = "${var.project_name}-${var.trust_anchor_name}"
  enabled = true

  source {
    source_type = "CERTIFICATE_BUNDLE"
    source_data {
      x509_certificate_data = file(var.trust_anchor_ca_cert_path)
    }
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "aws_rolesanywhere_profile" "main" {
  name            = "${var.project_name}-${var.profile_name}"
  enabled         = true
  duration_seconds = 3600
  role_arns        = [aws_iam_role.workload_role.arn]

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}
