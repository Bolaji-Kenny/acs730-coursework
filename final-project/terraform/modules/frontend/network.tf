data "aws_instance" "workstation" {
  filter {
    name   = "private-ip-address"
    values = ["172.31.20.90"]
  }

  filter {
    name   = "instance-state-name"
    values = ["running"]
  }
}

resource "aws_security_group_rule" "api_bridge" {
  type                     = "ingress"
  description              = "Final project API from frontend"
  from_port                = 30081
  to_port                  = 30081
  protocol                 = "tcp"
  security_group_id        = one(data.aws_instance.workstation.vpc_security_group_ids)
  source_security_group_id = aws_security_group.frontend.id
}
