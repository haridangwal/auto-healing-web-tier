output "alb_dns_name" {
  description = "Public DNS name of the application load balancer."
  value       = module.web_tier.alb_dns_name
}

output "website_url" {
  description = "HTTP URL for the demo web page."
  value       = "http://${module.web_tier.alb_dns_name}"
}

output "autoscaling_group_name" {
  description = "Auto Scaling Group name used for self-healing tests."
  value       = module.web_tier.autoscaling_group_name
}
