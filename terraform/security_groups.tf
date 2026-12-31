# Node 1: Splunk Core
resource "aws_security_group" "node1_sg" {
  name        = "splunk-node1-core-sg"
  description = "Allow Splunk Web from students and 9997 from Node 3"
  vpc_id      = aws_vpc.lab_vpc.id

  ingress {
    description = "Splunk Web"
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = var.student_cidrs
  }

  ingress {
    description     = "Splunk Receiving from Node 3"
    from_port       = 9997
    to_port         = 9997
    protocol        = "tcp"
    security_groups = [aws_security_group.node3_sg.id]
  }

  ingress {
    description = "SSH Troubleshooting"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.student_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Node 2: Splunk Sandboxes (Isolated from Node 1 & 3)
resource "aws_security_group" "node2_sg" {
  name        = "splunk-node2-sandboxes-sg"
  description = "Allow ports 8001-8020 from students; isolated from internal nodes"
  vpc_id      = aws_vpc.lab_vpc.id

  ingress {
    description = "Student Docker Splunk Ports"
    from_port   = 8001
    to_port     = 8020
    protocol    = "tcp"
    cidr_blocks = var.student_cidrs
  }

  ingress {
    description = "SSH Troubleshooting"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.student_cidrs
  }

  # Egress only to internet (for Docker Hub pulls), blocking VPC internal traffic
  egress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Node 3: Splunk Universal Forwarder
resource "aws_security_group" "node3_sg" {
  name        = "splunk-node3-uf-sg"
  description = "Allow outbound 9997 to Node 1 and internet for package download"
  vpc_id      = aws_vpc.lab_vpc.id

  ingress {
    description = "SSH Troubleshooting"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.student_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

