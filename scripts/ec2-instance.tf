# Minimal EC2 instance
# Provision infrastructure

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_instance" "server" {
  ami           = "ami-123"
  instance_type = "t2.micro"
}

