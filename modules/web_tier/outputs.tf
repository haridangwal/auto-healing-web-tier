output "alb_dns_name" {
  description = "ALB DNS name."
  value       = aws_lb.web.dns_name
}

output "autoscaling_group_name" {
  description = "Auto Scaling Group name."
  value       = aws_autoscaling_group.web.name
}
