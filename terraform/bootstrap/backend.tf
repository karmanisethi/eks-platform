terraform {
  backend "s3" {
    bucket       = "eks-platform-tfstate-faa343e8"
    key          = "bootstrap/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
