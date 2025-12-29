# Output Values for FastAPI LocalStack GitOps Engine Terraform Configuration
# These outputs provide important information about created resources

# ============================================================================
# S3 BUCKET OUTPUTS
# ============================================================================

output "s3_bucket_names" {
  description = "List of created S3 bucket names"
  value       = var.enable_s3 ? aws_s3_bucket.app_buckets[*].bucket : []
}

output "s3_bucket_arns" {
  description = "List of created S3 bucket ARNs"
  value       = var.enable_s3 ? aws_s3_bucket.app_buckets[*].arn : []
}

output "s3_bucket_urls" {
  description = "List of created S3 bucket URLs"
  value       = var.enable_s3 ? aws_s3_bucket.app_buckets[*].bucket_domain_name : []
}

# ============================================================================
# IAM OUTPUTS
# ============================================================================

output "iam_user_arn" {
  description = "ARN of the created IAM user"
  value       = var.enable_iam && var.create_iam_user ? aws_iam_user.app_user[0].arn : null
}

output "iam_user_name" {
  description = "Name of the created IAM user"
  value       = var.enable_iam && var.create_iam_user ? aws_iam_user.app_user[0].name : null
}

output "iam_role_arn" {
  description = "ARN of the created IAM role"
  value       = var.enable_iam && var.create_iam_role ? aws_iam_role.app_role[0].arn : null
}

output "iam_role_name" {
  description = "Name of the created IAM role"
  value       = var.enable_iam && var.create_iam_role ? aws_iam_role.app_role[0].name : null
}

# ============================================================================
# DYNAMODB OUTPUTS
# ============================================================================

output "dynamodb_table_names" {
  description = "List of created DynamoDB table names"
  value       = var.enable_dynamodb ? aws_dynamodb_table.app_tables[*].name : []
}

output "dynamodb_table_arns" {
  description = "List of created DynamoDB table ARNs"
  value       = var.enable_dynamodb ? aws_dynamodb_table.app_tables[*].arn : []
}

output "dynamodb_table_stream_arns" {
  description = "List of created DynamoDB table stream ARNs"
  value       = var.enable_dynamodb ? aws_dynamodb_table.app_tables[*].stream_arn : []
}

# ============================================================================
# SNS OUTPUTS
# ============================================================================

output "sns_topic_arns" {
  description = "List of created SNS topic ARNs"
  value       = var.enable_sns ? aws_sns_topic.app_topics[*].arn : []
}

output "sns_topic_names" {
  description = "List of created SNS topic names"
  value       = var.enable_sns ? aws_sns_topic.app_topics[*].name : []
}

# ============================================================================
# SQS OUTPUTS
# ============================================================================

output "sqs_queue_urls" {
  description = "List of created SQS queue URLs"
  value       = var.enable_sqs ? aws_sqs_queue.app_queues[*].url : []
}

output "sqs_queue_arns" {
  description = "List of created SQS queue ARNs"
  value       = var.enable_sqs ? aws_sqs_queue.app_queues[*].arn : []
}

output "sqs_dlq_queue_urls" {
  description = "List of created SQS dead letter queue URLs"
  value       = var.enable_sqs ? aws_sqs_queue.app_dlq_queues[*].url : []
}

# ============================================================================
# CLOUDWATCH OUTPUTS
# ============================================================================

output "cloudwatch_log_group_arns" {
  description = "List of created CloudWatch log group ARNs"
  value       = var.enable_cloudwatch ? aws_cloudwatch_log_group.app_log_groups[*].arn : []
}

output "application_log_group_arn" {
  description = "ARN of the application CloudWatch log group"
  value       = var.enable_cloudwatch ? aws_cloudwatch_log_group.application_log_group[0].arn : null
}

output "access_log_group_arn" {
  description = "ARN of the access CloudWatch log group"
  value       = var.enable_cloudwatch ? aws_cloudwatch_log_group.access_log_group[0].arn : null
}

output "dashboard_name" {
  description = "Name of the created CloudWatch dashboard"
  value       = var.enable_cloudwatch && var.create_dashboard ? aws_cloudwatch_dashboard.app_dashboard[0].dashboard_name : null
}

# ============================================================================
# VPC OUTPUTS (if enabled)
# ============================================================================

output "vpc_id" {
  description = "ID of the created VPC"
  value       = var.enable_vpc ? aws_vpc.main[0].id : null
}

output "vpc_cidr_block" {
  description = "CIDR block of the created VPC"
  value       = var.enable_vpc ? aws_vpc.main[0].cidr_block : null
}

output "subnet_ids" {
  description = "List of created subnet IDs"
  value       = var.enable_vpc ? aws_subnet.public[*].id : []
}

output "security_group_id" {
  description = "ID of the created security group"
  value       = var.enable_vpc ? aws_security_group.app_sg[0].id : null
}

output "nat_gateway_id" {
  description = "ID of the created NAT gateway"
  value       = var.enable_vpc ? aws_nat_gateway.main[0].id : null
}

output "internet_gateway_id" {
  description = "ID of the created internet gateway"
  value       = var.enable_vpc ? aws_internet_gateway.main[0].id : null
}

# ============================================================================
# SUMMARY OUTPUTS
# ============================================================================

output "resource_summary" {
  description = "Summary of created resources"
  value = {
    s3_buckets           = var.enable_s3 ? length(aws_s3_bucket.app_buckets) : 0
    iam_users            = var.enable_iam && var.create_iam_user ? 1 : 0
    iam_roles            = var.enable_iam && var.create_iam_role ? 1 : 0
    dynamodb_tables      = var.enable_dynamodb ? length(aws_dynamodb_table.app_tables) : 0
    sns_topics           = var.enable_sns ? length(aws_sns_topic.app_topics) : 0
    sqs_queues           = var.enable_sqs ? length(aws_sqs_queue.app_queues) : 0
    log_groups           = var.enable_cloudwatch ? length(aws_cloudwatch_log_group.app_log_groups) : 0
    vpc_enabled          = var.enable_vpc
    dashboard_created    = var.enable_cloudwatch && var.create_dashboard
  }
}

output "localstack_connection_info" {
  description = "LocalStack connection information for the application"
  value = {
    endpoint     = var.localstack_endpoint
    region       = var.aws_region
    access_key   = var.aws_access_key
    environment  = var.environment
    project_name = var.project_name
  }
}

output "application_endpoints" {
  description = "Application endpoints and connection information"
  value = {
    s3_endpoints = var.enable_s3 ? [
      for bucket in aws_s3_bucket.app_buckets : {
        name = bucket.bucket
        url  = "https://${bucket.bucket}.s3.${var.aws_region}.amazonaws.com"
      }
    ] : []
    
    sqs_endpoints = var.enable_sqs ? [
      for queue in aws_sqs_queue.app_queues : {
        name = queue.name
        url  = queue.url
        arn  = queue.arn
      }
    ] : []
    
    sns_endpoints = var.enable_sns ? [
      for topic in aws_sns_topic.app_topics : {
        name = topic.name
        arn  = topic.arn
      }
    ] : []
    
    dynamodb_tables = var.enable_dynamodb ? [
      for table in aws_dynamodb_table.app_tables : {
        name = table.name
        arn  = table.arn
        stream_arn = table.stream_arn
      }
    ] : []
  }
}

output "deployment_commands" {
  description = "Useful commands for deploying and testing the application"
  value = {
    # Terraform commands
    terraform_init     = "cd terraform && terraform init"
    terraform_plan     = "cd terraform && terraform plan -var='environment=${var.environment}'"
    terraform_apply    = "cd terraform && terraform apply -var='environment=${var.environment}' -auto-approve"
    terraform_destroy  = "cd terraform && terraform destroy -var='environment=${var.environment}' -auto-approve"
    
    # LocalStack commands
    start_localstack   = "localstack start -d"
    localstack_status  = "localstack status"
    
    # Docker commands for local testing
    build_image        = "docker build -t fastapi-app:latest ./app"
    run_container      = "docker run -p 8000:8000 -e LOCALSTACK_ENDPOINT=http://host.docker.internal:4566 fastapi-app:latest"
    
    # Environment variables for application
    env_vars = {
      LOCALSTACK_ENDPOINT = var.localstack_endpoint
      AWS_REGION         = var.aws_region
      AWS_ACCESS_KEY_ID  = var.aws_access_key
      AWS_SECRET_ACCESS_KEY = var.aws_secret_key
      ENVIRONMENT        = var.environment
    }
  }
}
