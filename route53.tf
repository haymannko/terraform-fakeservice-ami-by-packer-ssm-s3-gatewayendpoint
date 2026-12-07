resource "aws_route53_zone" "main" {
  name = "helloworld.io"

  vpc {
    vpc_id = aws_vpc.frontend_vpc.id
  }
  # lifecycle {
  #   ignore_changes = [vpc]
  # }

  # Add multiple `vpc` blocks to associate additional VPCs
  # vpc {
  #   vpc_id = aws_vpc.secondary.id
  # }
}

# resource "aws_route53_zone_association" "associate_wit_frontend_vpc" {
#   zone_id    = aws_route53_zone.main.zone_id
#   vpc_id     = aws_vpc.frontend_vpc.id
#   vpc_region = var.region
# }

resource "aws_route53_record" "profile" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "profile.helloworld.io"
  type    = "A"
  ttl     = 30
  records = [aws_instance.frontend_private_instance01.private_ip]
}

resource "aws_route53_record" "account" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "account.helloworld.io"
  type    = "A"
  ttl     = 30
  records = [aws_instance.frontend_private_instance02.private_ip]
}

resource "aws_route53_record" "statement" {
  zone_id = aws_route53_zone.main.zone_id
  name    = "statement.helloworld.io"
  type    = "A"
  ttl     = 30
  records = [aws_instance.frontend_private_instance03.private_ip]
}
