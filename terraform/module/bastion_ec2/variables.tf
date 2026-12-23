variable "project" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_id" {
  description = "Public subnet where the tools EC2 will live"
  type        = string
}

variable "allowed_ssh_cidr" {
  description = "Your laptop's public IP in CIDR, e.g. 203.0.113.5/32"
  type        = string
}

variable "key_name" {
  description = "Existing EC2 key pair name in ap-south-1"
  type        = string
}

variable "instance_type" {
  default = "t3.large"
}

variable "tags" {
  type = map(string)
}