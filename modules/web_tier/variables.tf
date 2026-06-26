variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for the ALB and ASG."
  type        = list(string)
}

variable "alb_security_group" {
  description = "Security group ID attached to the ALB."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for the web tier."
  type        = string
}

variable "desired_capacity" {
  description = "Desired ASG capacity."
  type        = number
}

variable "min_size" {
  description = "Minimum ASG capacity."
  type        = number
}

variable "max_size" {
  description = "Maximum ASG capacity."
  type        = number
}

variable "container_image" {
  description = "Optional container image to run. Empty string uses local NGINX install."
  type        = string
}
