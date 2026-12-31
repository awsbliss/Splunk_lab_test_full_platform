resource "aws_iam_role" "scheduler_role" {
  name = "splunk-lab-eventbridge-scheduler-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "https://amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy" "scheduler_ec2_policy" {
  name = "stop-ec2-instances-policy"
  role = aws_iam_role.scheduler_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ec2:StopInstances"]
      Resource = [
        aws_instance.node1_core.arn,
        aws_instance.node2_sandboxes.arn,
        aws_instance.node3_forwarder.arn
      ]
    }]
  })
}

resource "aws_scheduler_schedule" "nightly_shutdown" {
  name       = "splunk-lab-nightly-shutdown"
  group_name = "default"

  flexible_time_window {
    mode = "OFF"
  }

  # 9:30 PM IST = 16:00 UTC
  schedule_expression          = "cron(0 16 * * ? *)"
  schedule_expression_timezone = "UTC"

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ec2:stopInstances"
    role_arn = aws_iam_role.scheduler_role.arn

    input = jsonencode({
      InstanceIds = [
        aws_instance.node1_core.id,
        aws_instance.node2_sandboxes.id,
        aws_instance.node3_forwarder.id
      ]
    })
  }
}

