provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "eks-platform"
      Environment = "prod"
      ManagedBy   = "terraform"
      Repo        = "karmanisethi/eks-platform"
    }
  }
}
