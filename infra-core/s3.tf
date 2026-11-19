resource "random_id" "bucket_suffix" {
  byte_length = 4
}

locals {
  reports_bucket_name = "${var.project_name}-reports-${random_id.bucket_suffix.hex}"
  reports_bucket_arn  = "arn:aws:s3:::${local.reports_bucket_name}"
}

resource "null_resource" "create_reports_bucket" {
  triggers = {
    bucket_name = local.reports_bucket_name
  }

  provisioner "local-exec" {
    command = "aws s3api create-bucket --bucket ${local.reports_bucket_name} --region ${var.aws_region}"
  }

  provisioner "local-exec" {
    when    = destroy
    command = "aws s3 rb s3://${self.triggers.bucket_name} --force || true"
  }
}

resource "aws_s3_bucket_versioning" "reports" {
  depends_on = [null_resource.create_reports_bucket]
  bucket     = local.reports_bucket_name
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "reports" {
  depends_on              = [null_resource.create_reports_bucket]
  bucket                  = local.reports_bucket_name
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "deny_delete" {
  depends_on = [aws_s3_bucket_public_access_block.reports]
  bucket     = local.reports_bucket_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyReportDeletionForAuditCompliance"
        Effect    = "Deny"
        Principal = "*"
        Action = [
          "s3:DeleteObject",
          "s3:DeleteObjectVersion"
        ]
        Resource = "${local.reports_bucket_arn}/*"
      }
    ]
  })
}

resource "aws_s3_bucket_lifecycle_configuration" "reports" {
  depends_on = [aws_s3_bucket_versioning.reports]
  bucket     = local.reports_bucket_name

  rule {
    id     = "archive-old-reports"
    status = "Enabled"

    filter {}

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER"
    }
  }
}
