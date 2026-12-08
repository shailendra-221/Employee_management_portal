variable "aws_region" {
  description = "AWS region in which to create the portal infrastructure."
  type        = string
  default     = "us-east-1"
}

variable "admin_cidr" {
  description = "Your public IPv4 CIDR allowed to SSH and access the Nagios UI, for example 203.0.113.10/32."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.admin_cidr))
    error_message = "admin_cidr must be a valid IPv4 CIDR, preferably restricted to your IP with /32."
  }
}

variable "ec2_key_name" {
  description = "Name of an existing EC2 key pair in aws_region."
  type        = string
}

variable "management_instance_type" {
  description = "EC2 instance type for Puppet Server and Nagios."
  type        = string
  default     = "t3.small"
}

variable "app_instance_type" {
  description = "EC2 instance type for the employee portal."
  type        = string
  default     = "t3.micro"
}

variable "app_cidr" {
  description = "IPv4 CIDR allowed to access the employee portal over HTTP/HTTPS."
  type        = string
  default     = "0.0.0.0/0"

  validation {
    condition     = can(cidrnetmask(var.app_cidr))
    error_message = "app_cidr must be a valid IPv4 CIDR."
  }
}
