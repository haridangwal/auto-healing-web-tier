locals {
  name_prefix = lower("${var.project}-${var.environment}")

  common_tags = merge({
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
    Purpose     = "auto-healing-web-tier"
  }, var.tags)
}

module "network" {
  source = "./modules/network"

  name_prefix         = local.name_prefix
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidrs = var.public_subnet_cidrs
  allowed_http_cidr   = var.allowed_http_cidr
}

module "web_tier" {
  source = "./modules/web_tier"

  name_prefix        = local.name_prefix
  vpc_id             = module.network.vpc_id
  public_subnet_ids  = module.network.public_subnet_ids
  alb_security_group = module.network.alb_security_group_id
  instance_type      = var.instance_type
  desired_capacity   = var.desired_capacity
  min_size           = var.min_size
  max_size           = var.max_size
  container_image    = var.container_image
}
