
locals {
  environments = {
    dev = {
      security_group_id = var.dev_ecs_sg_id
    }

    prod = {
      security_group_id = var.prod_ecs_sg_id
    }
  }
}

# ECS Clusters
resource "aws_ecs_cluster" "app" {
  for_each = local.environments

  name = "${var.project_name}-${each.key}-cluster"
}

# CloudWatch Log Groups
resource "aws_cloudwatch_log_group" "app" {
  for_each = local.environments

  name              = "/ecs/${var.project_name}/${each.key}"
  retention_in_days = 30
}

# ECS Task Definitions
resource "aws_ecs_task_definition" "app" {
  for_each = local.environments

  family                   = "${var.project_name}-${each.key}-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]

  cpu    = "512"
  memory = "1024"

  execution_role_arn = var.execution_role_arns[each.key]
  task_role_arn      = var.task_role_arns[each.key]

  volume {
    name = "pdf-storage"

    efs_volume_configuration {
      file_system_id     = var.efs_file_system_id
      transit_encryption = "ENABLED"

      authorization_config {
        access_point_id = var.efs_access_point_ids[each.key]
        iam             = "ENABLED"
      }
    }
  }

  container_definitions = jsonencode([
    {
      name      = "${var.project_name}-container"
      image     = "${var.repository_url}:${var.image_tags[each.key]}"
      essential = true

      portMappings = [
        {
          containerPort = var.app_port
          hostPort      = var.app_port
          protocol      = "tcp"
        }
      ]

      environment = [
        {
          name  = "SERVER_PORT"
          value = tostring(var.app_port)
        },
        {
          name  = "PDF_STORAGE_PATH"
          value = "/mnt/veridox/pdfs"
        },
        {
          name  = "TESSDATA_PATH"
          value = "/app/tessdata"
        }
      ]

      secrets = [
        {
          name      = "MONGODB_URI"
          valueFrom = "/veridox/${each.key}/application/mongodb_uri"
        },
        {
          name      = "GROQ_API_KEY"
          valueFrom = "/veridox/${each.key}/application/groq_api_key"
        },
        {
          name      = "GROQ_BASE_URL"
          valueFrom = "/veridox/${each.key}/application/groq_base_url"
        },
        {
          name      = "GROQ_CHAT_MODEL"
          valueFrom = "/veridox/${each.key}/application/groq_chat_model"
        },
        {
          name      = "GROQ_ANALYSIS_MODEL"
          valueFrom = "/veridox/${each.key}/application/groq_analysis_model"
        },
        {
          name      = "GROQ_TEMPERATURE"
          valueFrom = "/veridox/${each.key}/application/groq_temperature"
        },
        {
          name      = "GOOGLE_CLIENT_ID"
          valueFrom = "/veridox/${each.key}/application/google_client_id"
        },
        {
          name      = "GOOGLE_CLIENT_SECRET"
          valueFrom = "/veridox/${each.key}/application/google_client_secret"
        },
        {
          name      = "JWT_SECRET"
          valueFrom = "/veridox/${each.key}/application/jwt_secret"
        },
        {
          name      = "JWT_EXPIRATION"
          valueFrom = "/veridox/${each.key}/application/jwt_expiration"
        },
        {
          name      = "APP_FRONTEND_URL"
          valueFrom = "/veridox/${each.key}/application/app_frontend_url"
        },
        {
          name      = "BREVO_API_KEY"
          valueFrom = "/veridox/${each.key}/application/brevo_api_key"
        },
        {
          name      = "EMAIL_SENDER"
          valueFrom = "/veridox/${each.key}/application/email_sender"
        },
        {
          name      = "EMAIL_SENDER_NAME"
          valueFrom = "/veridox/${each.key}/application/email_sender_name"
        }
      ]

      mountPoints = [
        {
          sourceVolume  = "pdf-storage"
          containerPath = "/mnt/veridox/pdfs"
          readOnly      = false
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.app[each.key].name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "veridox"
        }
      }
    }
  ])
}

# ECS Services
resource "aws_ecs_service" "app" {
  for_each = local.environments

  name                   = "${var.project_name}-${each.key}-service"
  cluster                = aws_ecs_cluster.app[each.key].id
  task_definition        = aws_ecs_task_definition.app[each.key].arn
  enable_execute_command = true
  desired_count          = var.desired_counts[each.key]
  launch_type            = "FARGATE"

  platform_version = "LATEST"

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [each.value.security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.target_group_arns[each.key]
    container_name   = "${var.project_name}-container"
    container_port   = var.app_port
  }

  depends_on = [
    aws_cloudwatch_log_group.app
  ]
}
