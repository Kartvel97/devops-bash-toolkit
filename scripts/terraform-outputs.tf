# Terraform outputs
# Get information about created resources

output "instance_ip" {
  description = "Public IP of the EC2 instance"
  value       = aws_instance.server.public_ip
}

output "instance_id" {
  description = "ID of the EC2 instance"
  value       = aws_instance.server.id
}

output "security_group_id" {
  description = "ID of the security group"
  value       = aws_security_group.web.id
}

