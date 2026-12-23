# ---------- IAM role for the tools EC2 ----------
resource "aws_iam_role" "tools" {
  name = "${var.project}-tools-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = var.tags
}

# Learning: broad access so terraform/kubectl/helm/jenkins all work.
# Strict prod: replace with specific managed policies.
resource "aws_iam_role_policy_attachment" "tools_admin" {
  role       = aws_iam_role.tools.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_instance_profile" "tools" {
  name = "${var.project}-tools-profile"
  role = aws_iam_role.tools.name
}

# ---------- Security group: SSH only from your IP ----------
resource "aws_security_group" "tools" {
  name        = "${var.project}-tools-sg"
  description = "SSH from allowed CIDR only"
  vpc_id      = var.vpc_id

  ingress {
    description = "SSH from your laptop"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.tags
}

# ---------- AMI: latest Ubuntu 22.04 LTS ----------
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical (official Ubuntu publisher)

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ---------- EC2 instance ----------
resource "aws_instance" "tools" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.tools.id]
  associate_public_ip_address = true
  key_name                    = var.key_name
  iam_instance_profile        = aws_iam_instance_profile.tools.name

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = file("${path.module}/install-tools.sh")

  tags = merge(var.tags, { Name = "${var.project}-tools" })

  depends_on = [aws_iam_instance_profile.tools]
}