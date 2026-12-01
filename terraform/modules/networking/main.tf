locals {
  subnet_specs = merge(
    { for i, cidr in var.public_subnet_cidrs : "public-${i + 1}" => { cidr = cidr, az = var.availability_zones[i], tier = "public", public_ip = true } },
    { for i, cidr in var.app_subnet_cidrs : "app-${i + 1}" => { cidr = cidr, az = var.availability_zones[i], tier = "application", public_ip = false } },
    { for i, cidr in var.db_subnet_cidrs : "db-${i + 1}" => { cidr = cidr, az = var.availability_zones[i], tier = "database", public_ip = false } }
  )
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = merge(var.tags, { Name = "${var.project_name}-vpc" })
}

resource "aws_subnet" "this" {
  for_each                = local.subnet_specs
  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = each.value.public_ip
  tags = merge(var.tags, {
    Name = "${var.project_name}-${each.key}"
    Tier = each.value.tier
  })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.project_name}-igw" })
}

resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = merge(var.tags, { Name = "${var.project_name}-nat-eip" })
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.allocation_id
  subnet_id     = aws_subnet.this["public-1"].id
  tags          = merge(var.tags, { Name = "${var.project_name}-nat" })
  depends_on    = [aws_internet_gateway.this]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.project_name}-public-rt" })
}

resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each       = { for i, cidr in var.public_subnet_cidrs : tostring(i) => cidr }
  subnet_id      = aws_subnet.this["public-${tonumber(each.key) + 1}"].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "app" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.project_name}-app-rt" })
}

resource "aws_route" "app_default" {
  route_table_id         = aws_route_table.app.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this.id
}

resource "aws_route_table_association" "app" {
  for_each       = { for i, cidr in var.app_subnet_cidrs : tostring(i) => cidr }
  subnet_id      = aws_subnet.this["app-${tonumber(each.key) + 1}"].id
  route_table_id = aws_route_table.app.id
}

resource "aws_route_table" "database" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.project_name}-db-rt" })
}

resource "aws_route_table_association" "database" {
  for_each       = { for i, cidr in var.db_subnet_cidrs : tostring(i) => cidr }
  subnet_id      = aws_subnet.this["db-${tonumber(each.key) + 1}"].id
  route_table_id = aws_route_table.database.id
}

