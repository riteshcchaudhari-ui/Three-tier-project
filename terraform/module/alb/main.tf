locals {
    oidc_host = replace(var.oidc_issuer_url, "https://", "")
}

resource "aws_iam_role" "alb_ingress_controller" {
    name = "${var.project}-alb-ingress-controller"

    assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [
            {
                Effect = "Allow"
                Principal = {
                    Federated = var.oidc_provider_arn
                }
                Action = "sts:AssumeRoleWithWebIdentity"
                Condition = {
                    StringEquals = {
                        "${local.oidc_host}:sub" = "system:serviceaccount:kube-system:alb-ingress-controller"
                        "${local.oidc_host}:aud" = "sts.amazonaws.com"
                    }
                }
            }
        ]
    })

    tags = var.tags
}

resource "aws_iam_role_policy_attachment" "alb_ingress_controller" {
    role       = aws_iam_role.alb_ingress_controller.name
    policy_arn = "arn:aws:iam::aws:policy/AWSLoadBalancerControllerIAMPolicy"
}