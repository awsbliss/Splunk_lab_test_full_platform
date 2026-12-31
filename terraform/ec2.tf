data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

# Node 1: Splunk Core
resource "aws_instance" "node1_core" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.xlarge"
  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.node1_sg.id]
  key_name               = var.key_name

  root_block_device {
    volume_size = 60
    volume_type = "gp3"
  }

  user_data = templatefile("${path.module}/../scripts/node1_splunk_core.sh", {
    admin_password   = var.splunk_admin_password
    student_password = var.student_password
  })

  tags = { Name = "Splunk-Node1-Core" }
}

# Node 2: Splunk Sandboxes
resource "aws_instance" "node2_sandboxes" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.2xlarge"
  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.node2_sg.id]
  key_name               = var.key_name

  root_block_device {
    volume_size = 100
    volume_type = "gp3"
  }

  user_data = templatefile("${path.module}/../scripts/node2_splunk_sandboxes.sh", {
    admin_password = var.splunk_admin_password
  })

  tags = { Name = "Splunk-Node2-Sandboxes" }
}

# Node 3: Splunk Universal Forwarder & Log Generator
resource "aws_instance" "node3_forwarder" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.medium"
  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.node3_sg.id]
  key_name               = var.key_name

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
  }

  user_data = templatefile("${path.module}/../scripts/node3_splunk_uf.sh", {
    node1_private_ip = aws_instance.node1_core.private_ip
    admin_password   = var.splunk_admin_password
  })

  depends_on = [aws_instance.node1_core]
  tags       = { Name = "Splunk-Node3-Forwarder" }
}

