data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_vpc" "portal" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "employee-portal-vpc"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.portal.id
  cidr_block              = "10.20.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "employee-portal-public"
  }
}

resource "aws_internet_gateway" "portal" {
  vpc_id = aws_vpc.portal.id

  tags = {
    Name = "employee-portal-igw"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.portal.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.portal.id
  }

  tags = {
    Name = "employee-portal-public"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "management" {
  name        = "employee-portal-management"
  description = "Puppet Server and Nagios access"
  vpc_id      = aws_vpc.portal.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "employee-portal-management"
  }
}

resource "aws_security_group" "app" {
  name        = "employee-portal-app"
  description = "Employee portal and Puppet agent access"
  vpc_id      = aws_vpc.portal.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "employee-portal-app"
  }
}

resource "aws_vpc_security_group_ingress_rule" "management_ssh" {
  security_group_id = aws_security_group.management.id
  description       = "SSH from administrator"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.admin_cidr
}

resource "aws_vpc_security_group_ingress_rule" "management_nagios" {
  security_group_id = aws_security_group.management.id
  description       = "Nagios UI from administrator"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = var.admin_cidr
}

resource "aws_vpc_security_group_ingress_rule" "management_puppet" {
  security_group_id            = aws_security_group.management.id
  description                  = "Puppet agent traffic from app server"
  ip_protocol                  = "tcp"
  from_port                    = 8140
  to_port                      = 8140
  referenced_security_group_id = aws_security_group.app.id
}

resource "aws_vpc_security_group_ingress_rule" "app_ssh" {
  security_group_id = aws_security_group.app.id
  description       = "SSH from administrator"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.admin_cidr
}

resource "aws_vpc_security_group_ingress_rule" "app_http" {
  security_group_id = aws_security_group.app.id
  description       = "Employee portal HTTP"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = var.app_cidr
}

resource "aws_vpc_security_group_ingress_rule" "app_https" {
  security_group_id = aws_security_group.app.id
  description       = "Employee portal HTTPS"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = var.app_cidr
}

resource "aws_vpc_security_group_ingress_rule" "app_nrpe" {
  security_group_id            = aws_security_group.app.id
  description                  = "NRPE checks from Nagios server"
  ip_protocol                  = "tcp"
  from_port                    = 5666
  to_port                      = 5666
  referenced_security_group_id = aws_security_group.management.id
}

resource "aws_instance" "management" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.management_instance_type
  key_name                    = var.ec2_key_name
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.management.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size = 12
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "mgmt-server"
    Role = "puppet-nagios"
  }
}

resource "aws_instance" "app" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.app_instance_type
  key_name                    = var.ec2_key_name
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.app.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size = 12
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "app-server"
    Role = "employee-portal"
  }
}
