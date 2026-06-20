# Security group for the Harness API host. The same box runs production
# (uvicorn :8000) and staging (uvicorn :8001) plus a local Redis (never exposed).

# Fall back to the account's default VPC when no vpc_id is supplied.
data "aws_vpc" "default" {
  count   = var.vpc_id == "" ? 1 : 0
  default = true
}

locals {
  vpc_id = var.vpc_id != "" ? var.vpc_id : data.aws_vpc.default[0].id
}

resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "Harness API host: SSH, web (proxied), uvicorn ports"
  vpc_id      = local.vpc_id

  tags = merge({ Name = "${var.name}-sg", ManagedBy = "terraform" }, var.tags)
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  for_each          = toset(var.ssh_ingress_cidrs)
  security_group_id = aws_security_group.this.id
  description       = "SSH"
  cidr_ipv4         = each.value
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  for_each          = toset(var.web_ingress_cidrs)
  security_group_id = aws_security_group.this.id
  description       = "HTTP (reverse proxy / Cloudflare origin)"
  cidr_ipv4         = each.value
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "https" {
  for_each          = toset(var.web_ingress_cidrs)
  security_group_id = aws_security_group.this.id
  description       = "HTTPS (reverse proxy / Cloudflare origin)"
  cidr_ipv4         = each.value
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "api_prod" {
  for_each          = toset(var.api_port_ingress_cidrs)
  security_group_id = aws_security_group.this.id
  description       = "uvicorn production"
  cidr_ipv4         = each.value
  from_port         = 8000
  to_port           = 8000
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "api_staging" {
  for_each          = toset(var.api_port_ingress_cidrs)
  security_group_id = aws_security_group.this.id
  description       = "uvicorn staging"
  cidr_ipv4         = each.value
  from_port         = 8001
  to_port           = 8001
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id
  description       = "All egress"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
