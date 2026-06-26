variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "ap-southeast-2"
}

variable "project" {
  description = "Short project name used in resource naming."
  type        = string
  default     = "autohealweb"
}

variable "environment" {
  description = "Environment name used in resource naming and tags."
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR range for the VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR ranges for public subnets across two availability zones."
  type        = list(string)
  default     = ["10.20.1.0/24", "10.20.2.0/24"]
}

variable "instance_type" {
  description = "EC2 instance type for the web tier. t4g.nano keeps demo costs low."
  type        = string
  default     = "t4g.nano"
}

variable "desired_capacity" {
  description = "Desired number of web instances. Two gives N+1 capacity for this demo."
  type        = number
  default     = 2
}

variable "min_size" {
  description = "Minimum number of web instances."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Maximum number of web instances."
  type        = number
  default     = 2
}

variable "allowed_http_cidr" {
  description = "CIDR allowed to access HTTP on the load balancer."
  type        = string
  default     = "0.0.0.0/0"
}

variable "container_image" {
  description = "Optional container image to run instead of installing local NGINX. Leave empty for default NGINX."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Additional resource tags."
  type        = map(string)
  default     = {}
}
