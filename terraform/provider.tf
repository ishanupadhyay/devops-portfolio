terraform {
  required_version = ">= 1.5.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "local" {
    path = "terraform.tfstate"
  }
}

# LocalStack Provider Configuration
# This provider simulates AWS services locally for development and testing
provider "aws" {
  region = var.aws_region
  
  # LocalStack endpoint configuration
  endpoints {
    s3             = var.localstack_endpoint
    iam            = var.localstack_endpoint
    sts            = var.localstack_endpoint
    cloudformation = var.localstack_endpoint
    cloudwatch     = var.localstack_endpoint
    dynamodb       = var.localstack_endpoint
    ec2            = var.localstack_endpoint
    ecs            = var.localstack_endpoint
    eks            = var.localstack_endpoint
    elasticache    = var.localstack_endpoint
    elasticsearch  = var.localstack_endpoint
    elb            = var.localstack_endpoint
    elbv2          = var.localstack_endpoint
    kinesis        = var.localstack_endpoint
    kms            = var.localstack_endpoint
    lambda         = var.localstack_endpoint
    rds            = var.localstack_endpoint
    redshift       = var.localstack_endpoint
    route53        = var.localstack_endpoint
    secretsmanager = var.localstack_endpoint
    ses            = var.localstack_endpoint
    sns            = var.localstack_endpoint
    sqs            = var.localstack_endpoint
    ssm            = var.localstack_endpoint
    stepfunctions  = var.localstack_endpoint
  }

  # Skip validation for LocalStack
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  access_key = var.aws_access_key
  secret_key = var.aws_secret_key
}

# Data sources for AWS account information
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# AWS Account ID for LocalStack (typically 000000000000)
locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
}

# Common tags for all resources
locals {
  common_tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
    Owner       = var.owner
    CreatedBy   = "FastAPI LocalStack GitOps Engine"
  }
}
