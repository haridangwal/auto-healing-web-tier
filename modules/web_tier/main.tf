data "aws_ssm_parameter" "amazon_linux_2023_arm64" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

locals {
  user_data_nginx     = file("${path.module}/user-data-nginx.sh")
  user_data_container = templatefile("${path.module}/user-data-container.sh.tftpl", { container_image = var.container_image })
  user_data           = var.container_image == "" ? local.user_data_nginx : local.user_data_container
}

resource "aws_security_group" "web" {
  name        = "sg-${var.name_prefix}-web"
  description = "Allow HTTP from the ALB to web instances"
  vpc_id      = var.vpc_id

  ingress {
    description     = "HTTP from ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [var.alb_security_group]
  }

  egress {
    description = "Allow outbound traffic for package installation and optional container pull"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "sg-${var.name_prefix}-web"
  }
}

resource "aws_lb" "web" {
  name               = "alb-${var.name_prefix}-web"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_security_group]
  subnets            = var.public_subnet_ids

  tags = {
    Name = "alb-${var.name_prefix}-web"
  }
}

resource "aws_lb_target_group" "web" {
  name     = "tg-${var.name_prefix}-web"
  port     = 80
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    enabled             = true
    path                = "/"
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "tg-${var.name_prefix}-web"
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.web.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web.arn
  }
}

resource "aws_launch_template" "web" {
  name_prefix   = "lt-${var.name_prefix}-web-"
  image_id      = data.aws_ssm_parameter.amazon_linux_2023_arm64.value
  instance_type = var.instance_type
  user_data     = base64encode(local.user_data)

  vpc_security_group_ids = [aws_security_group.web.id]

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "ec2-${var.name_prefix}-web"
    }
  }
}

resource "aws_autoscaling_group" "web" {
  name                = "asg-${var.name_prefix}-web"
  min_size            = var.min_size
  max_size            = var.max_size
  desired_capacity    = var.desired_capacity
  vpc_zone_identifier = var.public_subnet_ids
  target_group_arns   = [aws_lb_target_group.web.arn]
  health_check_type   = "ELB"
  health_check_grace_period = 120

  launch_template {
    id      = aws_launch_template.web.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "ec2-${var.name_prefix}-web"
    propagate_at_launch = true
  }
}
