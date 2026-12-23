output "instance_id" {
  value = aws_instance.tools.id
}

output "public_ip" {
  value = aws_instance.tools.public_ip
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/${var.key_name}.pem ubuntu@${aws_instance.tools.public_ip}"
}