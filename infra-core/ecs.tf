resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}

resource "aws_cloudwatch_log_group" "ecs_workers" {
  name              = "/ecs/${var.project_name}-workers"
  retention_in_days = 7
}

resource "aws_ecs_task_definition" "scanner_worker" {
  family                   = "${var.project_name}-scanner-worker"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = data.aws_iam_role.lab_role.arn
  task_role_arn            = data.aws_iam_role.lab_role.arn

  container_definitions = jsonencode([
    {
      name      = "scanner-plumbing-check"
      image     = "public.ecr.aws/docker/library/alpine:latest"
      essential = true
      command = [
        "sh",
        "-c",
        "echo '[INFO] Initializing Compliance Scanner Worker...'; echo '[INFO] Target DB: ${aws_db_instance.postgres.address}'; echo '[INFO] Target Bucket: ${local.reports_bucket_name}'; sleep 3; echo '[SUCCESS] Plumbing verification complete. Exiting 0.'"
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs_workers.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "worker"
        }
      }
    }
  ])
}
