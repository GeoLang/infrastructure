resource "aws_s3_bucket" "map_files" {
  count = var.enable_map_files ? 1 : 0

  # kept out of the name_prefix-* pattern the ecs task role can write to
  bucket = "${var.project_name}-map-files-${var.environment}"
  tags   = local.tags
}

resource "aws_s3_bucket_public_access_block" "map_files" {
  count = var.enable_map_files ? 1 : 0

  bucket                  = aws_s3_bucket.map_files[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_cors_configuration" "map_files" {
  count = var.enable_map_files ? 1 : 0

  bucket = aws_s3_bucket.map_files[0].id

  cors_rule {
    allowed_origins = ["*"]
    allowed_methods = ["GET", "HEAD"]
    allowed_headers = ["*"]
  }
}

resource "aws_s3_bucket_policy" "map_files" {
  count = var.enable_map_files ? 1 : 0

  bucket = aws_s3_bucket.map_files[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "cloudfront.amazonaws.com" }
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.map_files[0].arn}/*"
      Condition = {
        StringEquals = {
          "AWS:SourceArn" = aws_cloudfront_distribution.map_files[0].arn
        }
      }
    }]
  })

  depends_on = [aws_s3_bucket_public_access_block.map_files]
}

resource "aws_cloudfront_origin_access_control" "map_files" {
  count = var.enable_map_files ? 1 : 0

  name                              = "${local.name_prefix}-map-files"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

data "aws_cloudfront_cache_policy" "map_files" {
  count = var.enable_map_files ? 1 : 0

  name = "Managed-CachingOptimized"
}

data "aws_cloudfront_origin_request_policy" "map_files" {
  count = var.enable_map_files ? 1 : 0

  name = "Managed-CORS-S3Origin"
}

data "aws_cloudfront_response_headers_policy" "map_files" {
  count = var.enable_map_files ? 1 : 0

  name = "Managed-CORS-With-Preflight"
}

resource "aws_cloudfront_distribution" "map_files" {
  count = var.enable_map_files ? 1 : 0

  enabled         = true
  is_ipv6_enabled = true
  http_version    = "http2and3"
  comment         = "${local.name_prefix} map files"
  price_class     = "PriceClass_100" # US, Canada, Europe

  origin {
    domain_name              = aws_s3_bucket.map_files[0].bucket_regional_domain_name
    origin_id                = "map-files"
    origin_access_control_id = aws_cloudfront_origin_access_control.map_files[0].id
  }

  default_cache_behavior {
    target_origin_id           = "map-files"
    viewer_protocol_policy     = "https-only"
    allowed_methods            = ["GET", "HEAD", "OPTIONS"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = false
    cache_policy_id            = data.aws_cloudfront_cache_policy.map_files[0].id
    origin_request_policy_id   = data.aws_cloudfront_origin_request_policy.map_files[0].id
    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.map_files[0].id
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = merge(local.tags, { Name = "${local.name_prefix}-map-files" })
}
