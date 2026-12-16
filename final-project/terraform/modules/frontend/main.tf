variable "environment" {
  type = string
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "availability-zone"
    values = ["us-east-1a"]
  }

  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "frontend" {
  name_prefix = "acs730-final-${var.environment}-"
  description = "Final project frontend security group"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "HTTP from within the VPC"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [data.aws_vpc.default.cidr_block]
  }

  egress {
    description     = "Kubernetes API bridge"
    from_port       = 30081
    to_port         = 30081
    protocol        = "tcp"
    security_groups = [one(data.aws_instance.workstation.vpc_security_group_ids)]
  }

  # Justification: HTTPS required for SSM and package installation.
  # Scope: Temporary Learner Lab environment, TCP 443 only.
  # Residual risk: Outbound HTTPS to untrusted destinations.
  # Production alternative: VPC endpoints and controlled egress.
  # tfsec:ignore:aws-ec2-no-public-egress-sgr
  egress {
    description = "HTTPS for SSM and packages"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Project     = "acs730-final"
    Environment = var.environment
  }
}

resource "aws_instance" "frontend" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t3.micro"
  subnet_id                   = sort(data.aws_subnets.default.ids)[0]
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.frontend.id]
  iam_instance_profile        = "LabInstanceProfile"
  monitoring                  = true
  ebs_optimized               = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 8
  }

  tags = {
    Name        = "acs730-final-${var.environment}-frontend"
    Project     = "acs730-final"
    Environment = var.environment
    Role        = "frontend"
  }
}

resource "aws_cloudwatch_metric_alarm" "health" {
  alarm_name          = "acs730-final-${var.environment}-health"
  alarm_description   = "Frontend EC2 instance status check"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "StatusCheckFailed"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1
  treat_missing_data  = "missing"

  dimensions = {
    InstanceId = aws_instance.frontend.id
  }
}

output "instance_id" {
  value = aws_instance.frontend.id
}

output "private_ip" {
  value = aws_instance.frontend.private_ip
}

output "alarm_name" {
  value = aws_cloudwatch_metric_alarm.health.alarm_name
}
