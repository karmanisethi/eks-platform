# Not a secret. It exists to prove which pods can read it and which cannot.
resource "aws_ssm_parameter" "sample_app" {
  name  = "/eks-platform/staging/sample-app/message"
  type  = "String"
  value = "Hello from Parameter Store"
}

data "aws_iam_policy_document" "sample_app" {
  statement {
    actions   = ["ssm:GetParameter"]
    resources = [aws_ssm_parameter.sample_app.arn]
  }
}

module "sample_app_identity" {
  source = "../../modules/workload-identity"

  name            = "sample-app"
  cluster_name    = module.eks.cluster_name
  namespace       = "sample-app"
  service_account = "sample-app"
  policy_json     = data.aws_iam_policy_document.sample_app.json
}
