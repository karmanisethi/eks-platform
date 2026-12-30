terraform {
  backend "s3" {
    bucket       = "eks-platform-tfstate-faa343e8"
    key          = "staging/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
    encrypt      = true
  }
}
