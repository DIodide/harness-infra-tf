# The Harness API host (EC2) + its static Elastic IP + an SSM-enabled instance
# profile. SSM Session Manager is how ops connects without inbound SSH; the
# backend CD pipeline still rsyncs over SSH using the key pair.

data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = "${var.name}-role"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = merge({ ManagedBy = "terraform" }, var.tags)
}

# Least extra privilege: just enough for SSM Session Manager / run-command.
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "this" {
  name = "${var.name}-profile"
  role = aws_iam_role.this.name
}

resource "aws_instance" "this" {
  ami                    = var.ami
  instance_type          = var.instance_type
  key_name               = var.key_name
  vpc_security_group_ids = var.security_group_ids
  subnet_id              = var.subnet_id != "" ? var.subnet_id : null
  iam_instance_profile   = aws_iam_instance_profile.this.name
  user_data              = var.user_data != "" ? var.user_data : null

  root_block_device {
    volume_size = var.root_volume_gb
    volume_type = "gp3"
    encrypted   = true
  }

  metadata_options {
    http_tokens   = "required" # IMDSv2 only
    http_endpoint = "enabled"
  }

  tags = merge({ Name = var.name, ManagedBy = "terraform" }, var.tags)

  # This config adopts an already-running host. Ignore fields that would force a
  # destroy/recreate of the live box after `terraform import`. Remove these once
  # the AMI/user-data are managed from here intentionally.
  lifecycle {
    ignore_changes = [ami, user_data]
  }
}

resource "aws_eip" "this" {
  instance = aws_instance.this.id
  domain   = "vpc"
  tags     = merge({ Name = "${var.name}-eip", ManagedBy = "terraform" }, var.tags)
}
