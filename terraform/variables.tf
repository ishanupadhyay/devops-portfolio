# Input Variables for FastAPI LocalStack GitOps Engine Terraform Configuration

# AWS Configuration
variable "aws_region" {
  description = "AWS region for LocalStack simulation"
  type        = string
  default     = "us-east-1"
}

variable "aws_access_key" {
  description = "AWS access key for LocalStack (default: test)"
  type        = string
  default     = "test"
}

variable "aws_secret_key" {
  description = "AWS secret key for LocalStack (default: test)"
  type        = string
  default     = "test"
  sensitive   = true
}

variable "localstack_endpoint" {
  description = "LocalStack endpoint URL"
  type        = string
  default     = "http://localhost:4566"
}

# Environment Configuration
variable "environment" {
  description = "Environment name (development, staging, production)"
  type        = string
  default     = "development"
  validation {
    condition     = contains(["development", "staging", "production"], var.environment)
    error_message = "Environment must be one of: development, staging, production."
  }
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "fastapi-localstack-gitops"
}

variable "owner" {
  description = "Owner of the resources"
  type        = string
  default     = "DevOps Team"
}

# S3 Configuration
variable "enable_s3" {
  description = "Enable S3 bucket creation"
  type        = bool
  default     = true
}

variable "s3_bucket_names" {
  description = "List of S3 bucket names to create"
  type        = list(string)
  default     = [
    "fastapi-app-logs",
    "fastapi-app-data",
    "fastapi-app-backups",
    "fastapi-app-uploads"
  ]
}

variable "s3_bucket_versioning" {
  description = "Enable versioning for S3 buckets"
  type        = bool
  default     = true
}

variable "s3_bucket_encryption" {
  description = "Enable server-side encryption for S3 buckets"
  type        = bool
  default     = true
}

variable "s3_lifecycle_rules" {
  description = "Lifecycle rules for S3 buckets"
  type = list(object({
    id         = string
    status     = string
    enabled    = bool
    transition = optional(list(object({
      days          = number
      storage_class = string
    })))
    expiration = optional(object({
      days = number
    }))
  }))
  default = [
    {
      id      = "archive-logs-after-30-days"
      status  = "Enabled"
      enabled = true
      transition = [
        {
          days          = 30
          storage_class = "STANDARD_IA"
        },
        {
          days          = 90
          storage_class = "GLACIER"
        }
      ]
      expiration = {
        days = 365
      }
    }
  ]
}

# IAM Configuration
variable "enable_iam" {
  description = "Enable IAM resources creation"
  type        = bool
  default     = true
}

variable "create_iam_user" {
  description = "Create IAM user for application"
  type        = bool
  default     = true
}

variable "iam_user_name" {
  description = "Name of the IAM user"
  type        = string
  default     = "fastapi-app-user"
}

variable "create_iam_role" {
  description = "Create IAM role for application"
  type        = bool
  default     = true
}

variable "iam_role_name" {
  description = "Name of the IAM role"
  type        = string
  default     = "fastapi-app-role"
}

variable "iam_policy_arns" {
  description = "List of IAM policy ARNs to attach to role"
  type        = list(string)
  default = [
    "arn:aws:iam::aws:policy/AmazonS3FullAccess",
    "arn:aws:iam::aws:policy/CloudWatchLogsFullAccess"
  ]
}

# DynamoDB Configuration
variable "enable_dynamodb" {
  description = "Enable DynamoDB table creation"
  type        = bool
  default     = true
}

variable "dynamodb_tables" {
  description = "List of DynamoDB table configurations"
  type = list(object({
    name           = string
    billing_mode   = string
    read_capacity  = number
    write_capacity = number
    hash_key       = string
    range_key      = optional(string)
    attributes = list(object({
      name = string
      type = string
    }))
  }))
  default = [
    {
      name           = "fastapi-app-sessions"
      billing_mode   = "PAY_PER_REQUEST"
      read_capacity  = 5
      write_capacity = 5
      hash_key       = "session_id"
      range_key      = "created_at"
      attributes = [
        {
          name = "session_id"
          type = "S"
        },
        {
          name = "created_at"
          type = "S"
        }
      ]
    },
    {
      name           = "fastapi-app-users"
      billing_mode   = "PAY_PER_REQUEST"
      read_capacity  = 5
      write_capacity = 5
      hash_key       = "user_id"
      attributes = [
        {
          name = "user_id"
          type = "S"
        },
        {
          name = "email"
          type = "S"
        }
      ]
    }
  ]
}

# SNS/SQS Configuration
variable "enable_sns" {
  description = "Enable SNS topic creation"
  type        = bool
  default     = true
}

variable "sns_topics" {
  description = "List of SNS topic names"
  type        = list(string)
  default     = [
    "fastapi-app-notifications",
    "fastapi-app-alerts"
  ]
}

variable "enable_sqs" {
  description = "Enable SQS queue creation"
  type        = bool
  default     = true
}

variable "sqs_queues" {
  description = "List of SQS queue configurations"
  type = list(object({
    name                  = string
    visibility_timeout    = number
    message_retention     = number
    max_receive_count     = number
    delay_seconds         = number
    receive_message_wait  = number
  }))
  default = [
    {
      name                 = "fastapi-app-queue"
      visibility_timeout   = 30
      message_retention    = 345600
      max_receive_count    = 3
      delay_seconds        = 0
      receive_message_wait = 20
    }
  ]
}

# CloudWatch Configuration
variable "enable_cloudwatch" {
  description = "Enable CloudWatch resources"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "CloudWatch log retention period in days"
  type        = number
  default     = 30
}

variable "create_dashboard" {
  description = "Create CloudWatch dashboard"
  type        = bool
  default     = true
}

# VPC Configuration (for Kubernetes)
variable "enable_vpc" {
  description = "Enable VPC creation for EKS"
  type        = bool
  default     = false
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

# Resource Tags
variable "additional_tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}

# Terraform Settings
variable "force_destroy" {
  description = "Force destroy S3 buckets and DynamoDB tables on terraform destroy"
  type        = bool
  default     = false
}

variable "prevent_destroy" {
  description = "Prevent destruction of critical resources"
  type        = bool
  default     = false
}

# LocalStack Specific
variable "localstack_version" {
  description = "LocalStack version to use"
  type        = string
  default     = "2.3"
}

variable "localstack_services" {
  description = "List of LocalStack services to enable"
  type        = list(string)
  default = [
    "s3", "iam", "sts", "cloudformation", "cloudwatch", 
    "dynamodb", "ec2", "sqs", "sns", "lambda", "secretsmanager"
  ]
}
