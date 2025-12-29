# Main Terraform Configuration for FastAPI LocalStack GitOps Engine
# Creates S3 buckets, IAM roles, DynamoDB tables, SNS/SQS, and CloudWatch resources

# ============================================================================
# S3 BUCKETS
# ============================================================================

# S3 Buckets for application data and logs
resource "aws_s3_bucket" "app_buckets" {
  count  = var.enable_s3 ? length(var.s3_bucket_names) : 0
  bucket = var.s3_bucket_names[count.index]

  tags = merge(local.common_tags, var.additional_tags, {
    Name = var.s3_bucket_names[count.index]
    Type = "Application Bucket"
  })
}

# S3 Bucket Versioning
resource "aws_s3_bucket_versioning" "bucket_versioning" {
  count  = var.enable_s3 && var.s3_bucket_versioning ? length(var.s3_bucket_names) : 0
  bucket = aws_s3_bucket.app_buckets[count.index].id

  versioning_configuration {
    status = "Enabled"
  }
}

# S3 Bucket Server-Side Encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "bucket_encryption" {
  count  = var.enable_s3 && var.s3_bucket_encryption ? length(var.s3_bucket_names) : 0
  bucket = aws_s3_bucket.app_buckets[count.index].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# S3 Bucket Lifecycle Rules
resource "aws_s3_bucket_lifecycle_configuration" "bucket_lifecycle" {
  count  = var.enable_s3 ? length(var.s3_bucket_names) : 0
  bucket = aws_s3_bucket.app_buckets[count.index].id

  dynamic "rule" {
    for_each = var.s3_lifecycle_rules
    content {
      id     = rule.value.id
      status = rule.value.status

      dynamic "transition" {
        for_each = rule.value.transition
        content {
          days          = transition.value.days
          storage_class = transition.value.storage_class
        }
      }

      dynamic "expiration" {
        for_each = rule.value.expiration != null ? [rule.value.expiration] : []
        content {
          days = expiration.value.days
        }
      }
    }
  }
}

# S3 Bucket Public Access Block (for production security)
resource "aws_s3_bucket_public_access_block" "bucket_access_block" {
  count  = var.enable_s3 ? length(var.s3_bucket_names) : 0
  bucket = aws_s3_bucket.app_buckets[count.index].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ============================================================================
# IAM RESOURCES
# ============================================================================

# IAM User for Application
resource "aws_iam_user" "app_user" {
  count = var.enable_iam && var.create_iam_user ? 1 : 0
  name  = var.iam_user_name

  tags = merge(local.common_tags, var.additional_tags, {
    Name = var.iam_user_name
    Type = "Application User"
  })
}

# IAM Role for Application
resource "aws_iam_role" "app_role" {
  count = var.enable_iam && var.create_iam_role ? 1 : 0
  name  = var.iam_role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = ["lambda.amazonaws.com", "ecs-tasks.amazonaws.com"]
        }
      }
    ]
  })

  tags = merge(local.common_tags, var.additional_tags, {
    Name = var.iam_role_name
    Type = "Application Role"
  })
}

# IAM Role Policy Attachment
resource "aws_iam_role_policy_attachment" "app_role_policy_attach" {
  count      = var.enable_iam && var.create_iam_role ? length(var.iam_policy_arns) : 0
  role       = aws_iam_role.app_role[0].name
  policy_arn = var.iam_policy_arns[count.index]
}

# IAM User Policy for S3 Access
resource "aws_iam_user_policy" "app_user_s3_policy" {
  count = var.enable_iam && var.create_iam_user ? 1 : 0
  name  = "${var.iam_user_name}-s3-policy"
  user  = aws_iam_user.app_user[0].name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.app_buckets[*].arn,
          "${aws_s3_bucket.app_buckets[*].arn}/*"
        ]
      }
    ]
  })
}

# ============================================================================
# DYNAMODB TABLES
# ============================================================================

# DynamoDB Tables for Application Data
resource "aws_dynamodb_table" "app_tables" {
  count           = var.enable_dynamodb ? length(var.dynamodb_tables) : 0
  name            = var.dynamodb_tables[count.index].name
  billing_mode    = var.dynamodb_tables[count.index].billing_mode
  read_capacity   = var.dynamodb_tables[count.index].read_capacity
  write_capacity  = var.dynamodb_tables[count.index].write_capacity
  hash_key        = var.dynamodb_tables[count.index].hash_key
  range_key       = var.dynamodb_tables[count.index].range_key != null ? var.dynamodb_tables[count.index].range_key : null
  stream_enabled  = true
  stream_view_type = "NEW_AND_OLD_IMAGES"

  attribute {
    name = var.dynamodb_tables[count.index].hash_key
    type = var.dynamodb_tables[count.index].attributes[0].type
  }

  dynamic "attribute" {
    for_each = var.dynamodb_tables[count.index].range_key != null ? [1] : []
    content {
      name = var.dynamodb_tables[count.index].range_key
      type = var.dynamodb_tables[count.index].attributes[1].type
    }
  }

  tags = merge(local.common_tags, var.additional_tags, {
    Name = var.dynamodb_tables[count.index].name
    Type = "DynamoDB Table"
  })

  lifecycle {
    prevent_destroy = var.prevent_destroy
  }
}

# DynamoDB Table Point-in-time Recovery
resource "aws_dynamodb_table_point_in_time_recovery" "table_pitr" {
  count     = var.enable_dynamodb ? length(var.dynamodb_tables) : 0
  table_name = aws_dynamodb_table.app_tables[count.index].name
  enabled   = true
}

# ============================================================================
# SNS TOPICS
# ============================================================================

# SNS Topics for Notifications and Alerts
resource "aws_sns_topic" "app_topics" {
  count = var.enable_sns ? length(var.sns_topics) : 0
  name  = var.sns_topics[count.index]

  tags = merge(local.common_tags, var.additional_tags, {
    Name = var.sns_topics[count.index]
    Type = "SNS Topic"
  })
}

# SNS Topic Policy for application access
resource "aws_sns_topic_policy" "app_topics_policy" {
  count = var.enable_sns ? length(var.sns_topics) : 0
  arn   = aws_sns_topic.app_topics[count.index].arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "*"
        }
        Action = [
          "sns:Publish",
          "sns:Subscribe",
          "sns:Receive"
        ]
        Resource = aws_sns_topic.app_topics[count.index].arn
      }
    ]
  })
}

# ============================================================================
# SQS QUEUES
# ============================================================================

# SQS Queues for Message Processing
resource "aws_sqs_queue" "app_queues" {
  count = var.enable_sqs ? length(var.sqs_queues) : 0

  name = var.sqs_queues[count.index].name

  visibility_timeout_seconds = var.sqs_queues[count.index].visibility_timeout
  message_retention_seconds  = var.sqs_queues[count.index].message_retention
  receive_wait_time_seconds  = var.sqs_queues[count.index].receive_message_wait
  delay_seconds              = var.sqs_queues[count.index].delay_seconds

  tags = merge(local.common_tags, var.additional_tags, {
    Name = var.sqs_queues[count.index].name
    Type = "SQS Queue"
  })

  lifecycle {
    prevent_destroy = var.prevent_destroy
  }
}

# SQS Queue Dead Letter Queue
resource "aws_sqs_queue" "app_dlq_queues" {
  count = var.enable_sqs ? length(var.sqs_queues) : 0

  name = "${var.sqs_queues[count.index].name}-dlq"

  visibility_timeout_seconds = var.sqs_queues[count.index].visibility_timeout
  message_retention_seconds  = var.sqs_queues[count.index].message_retention * 7  # DLQ retains longer

  tags = merge(local.common_tags, var.additional_tags, {
    Name = "${var.sqs_queues[count.index].name}-dlq"
    Type = "SQS Dead Letter Queue"
  })
}

# SQS Redrive Policy for Dead Letter Queue
resource "aws_sqs_queue_redrive_policy" "queue_redrive_policy" {
  count              = var.enable_sqs ? length(var.sqs_queues) : 0
  queue_url          = aws_sqs_queue.app_queues[count.index].id
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.app_dlq_queues[count.index].arn
    maxReceiveCount     = var.sqs_queues[count.index].max_receive_count
  })
}

# SQS Queue Policy for application access
resource "aws_sqs_queue_policy" "app_queues_policy" {
  count = var.enable_sqs ? length(var.sqs_queues) : 0
  queue_url = aws_sqs_queue.app_queues[count.index].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "*"
        }
        Action = [
          "sqs:SendMessage",
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ]
        Resource = aws_sqs_queue.app_queues[count.index].arn
      }
    ]
  })
}

# ============================================================================
# CLOUDWATCH LOG GROUPS
# ============================================================================

# CloudWatch Log Groups for application logging
resource "aws_cloudwatch_log_group" "app_log_groups" {
  count = var.enable_cloudwatch ? length(var.s3_bucket_names) : 0
  name              = "/aws/lambda/${var.s3_bucket_names[count.index]}"
  retention_in_days = var.log_retention_days
}

# CloudWatch Log Group for application logs
resource "aws_cloudwatch_log_group" "application_log_group" {
  count = var.enable_cloudwatch ? 1 : 0
  name              = "/fastapi/application"
  retention_in_days = var.log_retention_days
}

# CloudWatch Log Group for access logs
resource "aws_cloudwatch_log_group" "access_log_group" {
  count = var.enable_cloudwatch ? 1 : 0
  name              = "/fastapi/access"
  retention_in_days = var.log_retention_days
}

# ============================================================================
# CLOUDWATCH DASHBOARD
# ============================================================================

resource "aws_cloudwatch_dashboard" "app_dashboard" {
  count = var.enable_cloudwatch && var.create_dashboard ? 1 : 0
  dashboard_name = "${var.project_name}-${var.environment}"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/S3", "NumberOfObjects", "BucketName", aws_s3_bucket.app_buckets[0].bucket, "StorageType", "AllStorageTypes"],
            [".", "BucketSizeBytes", ".", ".", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "S3 Metrics"
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/DynamoDB", "ConsumedReadCapacityUnits", "TableName", aws_dynamodb_table.app_tables[0].name],
            [".", "ConsumedWriteCapacityUnits", ".", "."],
            [".", "ThrottledRequests", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "DynamoDB Metrics"
        }
      }
    ]
  })

  tags = merge(local.common_tags, var.additional_tags, {
    Name = "${var.project_name}-${var.environment}"
    Type = "CloudWatch Dashboard"
  })
}

# ============================================================================
# SECURITY GROUPS (for EC2/ECS if needed)
# ============================================================================

# Security Group for application
resource "aws_security_group" "app_sg" {
  count = var.enable_vpc ? 1 : 0
  name_prefix = "${var.project_name}-"
  vpc_id      = aws_vpc.main[0].id

  ingress {
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP from internet"
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTPS from internet"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = merge(local.common_tags, var.additional_tags, {
    Name = "${var.project_name}-security-group"
    Type = "Security Group"
  })
}

# ============================================================================
# VPC RESOURCES (if enabled for EKS)
# ============================================================================

resource "aws_vpc" "main" {
  count = var.enable_vpc ? 1 : 0
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(local.common_tags, var.additional_tags, {
    Name = "${var.project_name}-vpc"
    Type = "VPC"
  })
}

resource "aws_internet_gateway" "main" {
  count = var.enable_vpc ? 1 : 0
  vpc_id = aws_vpc.main[0].id

  tags = merge(local.common_tags, var.additional_tags, {
    Name = "${var.project_name}-igw"
    Type = "Internet Gateway"
  })
}

resource "aws_subnet" "public" {
  count             = var.enable_vpc ? length(var.availability_zones) : 0
  vpc_id            = aws_vpc.main[0].id
  cidr_block        = "10.0.${count.index + 1}.0/24"
  availability_zone = var.availability_zones[count.index]

  map_public_ip_on_launch = true

  tags = merge(local.common_tags, var.additional_tags, {
    Name = "${var.project_name}-public-subnet-${count.index + 1}"
    Type = "Public Subnet"
  })
}

resource "aws_eip" "nat" {
  count     = var.enable_vpc ? 1 : 0
  domain    = "vpc"
  depends_on = [aws_internet_gateway.main]

  tags = merge(local.common_tags, var.additional_tags, {
    Name = "${var.project_name}-nat-eip"
    Type = "NAT Elastic IP"
  })
}

resource "aws_nat_gateway" "main" {
  count         = var.enable_vpc ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id
  depends_on    = [aws_internet_gateway.main]

  tags = merge(local.common_tags, var.additional_tags, {
    Name = "${var.project_name}-nat-gateway"
    Type = "NAT Gateway"
  })
}

resource "aws_route_table" "public" {
  count  = var.enable_vpc ? 1 : 0
  vpc_id = aws_vpc.main[0].id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main[0].id
  }

  tags = merge(local.common_tags, var.additional_tags, {
    Name = "${var.project_name}-public-rt"
    Type = "Public Route Table"
  })
}

resource "aws_route_table_association" "public" {
  count          = var.enable_vpc ? length(var.availability_zones) : 0
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public[0].id
}
