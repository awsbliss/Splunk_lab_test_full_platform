variable "aws_region" {
  default = "ap-southeast-2"
}

variable "student_cidrs" {
  description = "List of allowed student IP CIDRs"
  type        = list(string)
  default     = ["0.0.0.0/0"] # Restrict to classroom/VPN IPs if known
}

variable "key_name" {
  description = "EC2 Key Pair name"
  type        = string
}

variable "splunk_admin_password" {
  type      = string
  sensitive = true
}

variable "student_password" {
  type      = string
  sensitive = true
}

