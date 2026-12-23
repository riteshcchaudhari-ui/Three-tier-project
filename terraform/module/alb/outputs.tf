output "alb_controller_role_arn" {
  description = "IAM role ARN that the AWS Load Balancer Controller service account assumes"
  value       = aws_iam_role.alb_ingress_controller.arn
}