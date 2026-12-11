# tflint configuration.
# Run `make tflint` (it runs `tflint --init` first to fetch plugins).

config {
  call_module_type = "local"
  force            = false
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# VERIFY ON FIRST RUN: bump this to the newest tag at
# https://github.com/terraform-linters/tflint-ruleset-aws/releases
# `tflint --init` fails loudly if the tag does not exist.
plugin "aws" {
  enabled = true
  version = "0.42.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}

rule "terraform_naming_convention" {
  enabled = true
  format  = "snake_case"
}

rule "terraform_required_version" {
  enabled = true
}

rule "terraform_required_providers" {
  enabled = true
}

rule "terraform_unused_declarations" {
  enabled = true
}
