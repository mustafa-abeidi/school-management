terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.92"
    }
  }
  required_version = ">= 1.2"
}

provider "aws" {
  region = "us-east-2"
}

data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-resolute-26.04-amd64-server-*"]
  }

  owners = ["099720109477"]
}

resource "aws_key_pair" "jenkins_key" {
  key_name   = "group8-jenkins-key"
  public_key = file("/var/lib/jenkins/.ssh/id_rsa.pub")
}

resource "aws_instance" "app_server" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  key_name                    = aws_key_pair.jenkins_key.key_name
  vpc_security_group_ids      = ["sg-0db0f35ee39f2dc69"]
  associate_public_ip_address = true

  tags = {
    Name = "group8-terraform-server"
  }
}

output "server_public_ip" {
  description = "Public IP of the Terraform EC2 server"
  value       = aws_instance.app_server.public_ip
}
