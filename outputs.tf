# GeoLang Infrastructure - Outputs
#
# Platform endpoints and resource identifiers.

# ─── Access URLs ──────────────────────────────────────────────────────────────

output "platform_url" {
  description = "Primary platform URL"
  value = (
    var.enable_dns && var.domain_name != ""
    ? "https://${var.domain_name}"
    : var.enable_cdn
    ? "https://${module.cdn[0].domain_name}"
    : "http://${module.loadbalancer.alb_dns_name}"
  )
}

output "demo_landing_page_url" {
  description = "Static demo landing page with the wake button"
  value       = var.enable_demo_landing_page ? "${local.platform_origin}${local.demo_landing_page_path}/" : "Demo landing page disabled"
}

output "alb_dns_name" {
  description = "Application Load Balancer DNS name"
  value       = module.loadbalancer.alb_dns_name
}

output "cdn_domain" {
  description = "CloudFront CDN domain name"
  value       = var.enable_cdn ? module.cdn[0].domain_name : "CDN disabled"
}

# ─── Container Registry ──────────────────────────────────────────────────────

output "ecr_repositories" {
  description = "ECR repository URLs for each service"
  value       = module.ecr.repository_urls
}

# ─── Database ────────────────────────────────────────────────────────────────

output "database_endpoint" {
  description = "Aurora writer endpoint"
  value       = var.enable_database ? module.database[0].endpoint : "Database disabled"
}

output "database_master_user_secret_arn" {
  description = "Aurora managed master credential secret ARN"
  value       = var.enable_database ? module.database[0].master_user_secret_arn : "Database disabled"
}

# ─── DNS ──────────────────────────────────────────────────────────────────────

output "name_servers" {
  description = "Route53 name servers (set these at your domain registrar)"
  value       = var.enable_dns && var.domain_name != "" ? module.dns[0].name_servers : []
}

# ─── Monitoring ──────────────────────────────────────────────────────────────

output "dashboard_url" {
  description = "CloudWatch dashboard URL"
  value       = module.monitoring.dashboard_url
}

output "alerts_topic_arn" {
  description = "SNS topic ARN, subscribe your email for alerts"
  value       = module.monitoring.sns_topic_arn
}

# ─── S3 ──────────────────────────────────────────────────────────────────────

output "tiles_bucket" {
  description = "S3 bucket for tile and asset storage"
  value       = var.enable_s3_tiles ? aws_s3_bucket.tiles[0].id : "S3 disabled"
}

output "geokode_index_url" {
  description = "S3 prefix that holds one geokode index folder per version"
  value       = local.geokode_index_url
}

output "reference_data_url" {
  description = "S3 prefix that holds one folder of routing and tool data per version"
  value       = local.reference_data_url
}

# ─── ECS ──────────────────────────────────────────────────────────────────────

output "ecs_cluster" {
  description = "ECS cluster name"
  value       = module.ecs.cluster_name
}

output "service_discovery_namespace" {
  description = "Cloud Map namespace for inter-service DNS"
  value       = module.ecs.service_discovery_namespace
}

# ─── Bastion Host ────────────────────────────────────────────────────────────

output "bastion_ssm_command" {
  description = "SSM Session Manager command to connect to bastion"
  value       = var.enable_bastion ? module.bastion[0].ssm_connect_command : "Bastion disabled"
}

output "bastion_db_tunnel_command" {
  description = "SSM port-forwarding command for RDS access"
  value       = var.enable_bastion && var.enable_database ? module.bastion[0].db_tunnel_command : "Bastion or database disabled"
}

# ─── Autoscaling ─────────────────────────────────────────────────────────────

output "autoscaling_enabled" {
  description = "Whether autoscaling is enabled"
  value       = var.enable_autoscaling && var.runtime_secrets_ready
}

# ─── WAF ──────────────────────────────────────────────────────────────────────

output "waf_web_acl_id" {
  description = "WAF Web ACL ID"
  value       = var.enable_waf ? module.waf[0].web_acl_id : "WAF disabled"
}

# ─── EFS ──────────────────────────────────────────────────────────────────────

output "efs_file_system_id" {
  description = "EFS file system ID"
  value       = var.enable_efs ? module.storage[0].file_system_id : "EFS disabled"
}

output "efs_access_points" {
  description = "EFS access point IDs by workload"
  value       = var.enable_efs ? module.storage[0].access_points : {}
}

output "runtime_secret_arns" {
  description = "Runtime secret ARNs by purpose"
  value       = local.runtime_secret_arns
}

# ─── Security ────────────────────────────────────────────────────────────────

output "guardduty_detector_id" {
  description = "GuardDuty detector ID"
  value       = var.enable_security ? module.security[0].guardduty_detector_id : "Security module disabled"
}

output "vpc_flow_log_group" {
  description = "VPC Flow Logs CloudWatch log group"
  value       = var.enable_security ? module.security[0].flow_log_group : "Security module disabled"
}

# ─── Map files ───────────────────────────────────────────────────────────────

output "map_files_bucket" {
  description = "S3 bucket of the indoor map and places files"
  value       = var.enable_map_files ? aws_s3_bucket.map_files[0].id : "Map files disabled"
}

output "map_files_url" {
  description = "Address the viewer reads the indoor map and places files from"
  value       = var.enable_map_files ? "https://${aws_cloudfront_distribution.map_files[0].domain_name}" : "Map files disabled"
}

# ─── Backup ──────────────────────────────────────────────────────────────────

output "backup_vault_name" {
  description = "AWS Backup vault name"
  value       = var.enable_backup && var.enable_database ? module.backup[0].vault_name : "Backup disabled"
}
