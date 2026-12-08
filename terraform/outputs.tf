output "management_public_ip" {
  description = "Public IPv4 address for SSH and the Nagios UI."
  value       = aws_instance.management.public_ip
}

output "management_private_ip" {
  description = "Private IPv4 address to set as network::nagios_ip."
  value       = aws_instance.management.private_ip
}

output "app_public_ip" {
  description = "Public IPv4 address for the employee portal."
  value       = aws_instance.app.public_ip
}

output "app_private_ip" {
  description = "Private IPv4 address to set as network::app_ip."
  value       = aws_instance.app.private_ip
}
