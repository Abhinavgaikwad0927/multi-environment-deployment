
data "aws_iam_policy_document" "production_release" {
  statement {
    sid    = "ReadProductionRelease"
    effect = "Allow"

    actions = [
      "ssm:GetParameter"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/${var.project_name}/prod/release"
    ]
  }
}

resource "aws_iam_role_policy" "production_release" {
  name = "${var.project_name}-prod-release-read"

  role = module.iam.role_name

  policy = data.aws_iam_policy_document.production_release.json
}

