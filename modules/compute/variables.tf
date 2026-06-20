variable "name" {
  description = "Name for the instance and associated resources."
  type        = string
}

variable "ami" {
  description = "AMI ID (Amazon Linux 2023, x86_64, region-specific). The running host predates this config; see the import note in the README."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
  default     = "t3.small"
}

variable "key_name" {
  description = "Name of the EC2 key pair for SSH (used by the backend CD rsync deploy)."
  type        = string
}

variable "security_group_ids" {
  description = "Security group IDs to attach."
  type        = list(string)
}

variable "subnet_id" {
  description = "Subnet to launch in. Empty = let AWS pick a default-VPC subnet."
  type        = string
  default     = ""
}

variable "root_volume_gb" {
  description = "Root EBS volume size (GiB)."
  type        = number
  default     = 30
}

variable "user_data" {
  description = "Optional cloud-init/user-data. Leave empty when adopting an existing host (changes are ignored to avoid replacement)."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Extra tags."
  type        = map(string)
  default     = {}
}
