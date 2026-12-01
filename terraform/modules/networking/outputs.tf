output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  value = [for i in range(length(var.public_subnet_cidrs)) : aws_subnet.this["public-${i + 1}"].id]
}

output "app_subnet_ids" {
  value = [for i in range(length(var.app_subnet_cidrs)) : aws_subnet.this["app-${i + 1}"].id]
}

output "db_subnet_ids" {
  value = [for i in range(length(var.db_subnet_cidrs)) : aws_subnet.this["db-${i + 1}"].id]
}

output "availability_zones" {
  value = var.availability_zones
}
