data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # Private /19s (about 8,000 IPs each), because vpc-cni gives every pod a real VPC IP.
  # 10.0.0.0/19, 10.0.32.0/19, 10.0.64.0/19
  private_subnets = [for i in range(var.az_count) : cidrsubnet(var.cidr, 3, i)]

  # Public /24s placed after the private ranges, for load balancers and the NAT gateway.
  # 10.0.96.0/24, 10.0.97.0/24, 10.0.98.0/24
  public_subnets = [for i in range(var.az_count) : cidrsubnet(var.cidr, 8, 96 + i)]
}

# Flow logs are off on purpose: dev is a short-lived demo VPC with no real data, and flow logs
# add a CloudWatch log group and IAM role per environment (cost and more to clean up).
# A production VPC would turn them on.
#trivy:ignore:AVD-AWS-0178
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.9.0"

  name = var.name
  cidr = var.cidr
  azs  = local.azs

  private_subnets = local.private_subnets
  public_subnets  = local.public_subnets

  enable_nat_gateway     = true
  single_nat_gateway     = var.single_nat_gateway
  one_nat_gateway_per_az = !var.single_nat_gateway

  enable_dns_hostnames = true
  enable_dns_support   = true

  # Tags are owned here, not left to callers: missing tags never error at apply,
  # load balancers and Karpenter nodes just silently fail to appear later.
  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
    "karpenter.sh/discovery"          = var.cluster_name
  }

  tags = var.tags
}
