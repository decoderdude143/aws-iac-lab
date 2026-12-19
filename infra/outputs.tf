output "instance_id" {
  value = aws_instance.web.id
}

output "connect_command" {
  description = "Open a shell on the server with no SSH and no open ports"
  value       = "aws ssm start-session --target ${aws_instance.web.id} --region ${var.region}"
}

output "view_website_command" {
  description = "Forward the server's port 80 to http://localhost:8080 on your Mac"
  value       = "aws ssm start-session --target ${aws_instance.web.id} --region ${var.region} --document-name AWS-StartPortForwardingSession --parameters portNumber=80,localPortNumber=8080"
}

output "log_bucket" {
  value = aws_s3_bucket.logs.bucket
}
