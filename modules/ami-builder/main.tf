data "aws_ssm_parameter" "al2_ami" {
  name = "/aws/service/ami-amazon-linux-latest/amzn2-ami-hvm-x86_64-gp2"
}

data "aws_iam_policy_document" "imagebuilder_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "imagebuilder" {
  name               = "${var.project_name}-imagebuilder-role"
  assume_role_policy = data.aws_iam_policy_document.imagebuilder_assume_role.json
}

resource "aws_iam_role_policy_attachment" "imagebuilder_core" {
  role       = aws_iam_role.imagebuilder.name
  policy_arn = "arn:aws:iam::aws:policy/EC2InstanceProfileForImageBuilder"
}

resource "aws_iam_role_policy_attachment" "imagebuilder_ssm" {
  role       = aws_iam_role.imagebuilder.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "imagebuilder" {
  name = "${var.project_name}-imagebuilder-profile"
  role = aws_iam_role.imagebuilder.name
}

resource "aws_security_group" "imagebuilder" {
  name        = "${var.project_name}-imagebuilder-sg"
  description = "Outbound-only security group for EC2 Image Builder"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-imagebuilder-sg"
  }
}

resource "aws_vpc_security_group_egress_rule" "imagebuilder_https" {
  security_group_id = aws_security_group.imagebuilder.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "imagebuilder_to_ssm_endpoint" {
  security_group_id            = aws_security_group.imagebuilder.id
  referenced_security_group_id = var.ssm_endpoint_security_group_id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "imagebuilder_http" {
  security_group_id = aws_security_group.imagebuilder.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "imagebuilder_to_ssm_endpoint" {
  security_group_id            = var.ssm_endpoint_security_group_id
  referenced_security_group_id = aws_security_group.imagebuilder.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

resource "aws_imagebuilder_component" "docker_runtime" {
  name     = "${var.project_name}-docker-runtime"
  platform = "Linux"
  version  = var.recipe_version

  data = yamlencode({
    schemaVersion = 1.0
    phases = [
      {
        name = "build"
        steps = [
          {
            name   = "InstallPackagesAndDocker"
            action = "ExecuteBash"
            inputs = {
              commands = [
                "set -euo pipefail",
                "yum update -y",
                "amazon-linux-extras install -y docker",
                "yum install -y amazon-efs-utils amazon-cloudwatch-agent jq unzip",
                "mkdir -p /usr/libexec/docker/cli-plugins",
                "curl -fsSL https://github.com/docker/compose/releases/download/v2.29.7/docker-compose-linux-x86_64 -o /usr/libexec/docker/cli-plugins/docker-compose",
                "chmod +x /usr/libexec/docker/cli-plugins/docker-compose",
                "ln -sf /usr/libexec/docker/cli-plugins/docker-compose /usr/local/bin/docker-compose",
                "curl -fsSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o /tmp/awscliv2.zip",
                "unzip -q /tmp/awscliv2.zip -d /tmp",
                "/tmp/aws/install --update",
                "rm -rf /tmp/aws /tmp/awscliv2.zip",
                "usermod -aG docker ec2-user",
                "systemctl enable docker",
                "systemctl enable amazon-ssm-agent",
                "mkdir -p /opt/veridox /mnt/veridox/pdfs",
                "chown -R 1000:1000 /mnt/veridox/pdfs",
                <<-EOF
                cat <<'UNIT' > /etc/systemd/system/veridox-compose.service
                [Unit]
                Description=Veridox Multi-Container Docker Compose Stack
                Requires=docker.service
                After=docker.service network-online.target
                Wants=network-online.target

                [Service]
                Type=oneshot
                RemainAfterExit=yes
                WorkingDirectory=/opt/veridox
                ExecStart=/usr/local/bin/docker-compose --env-file /opt/veridox/.env -f /opt/veridox/docker-compose.prod.yml up -d --remove-orphans
                ExecStop=/usr/local/bin/docker-compose --env-file /opt/veridox/.env -f /opt/veridox/docker-compose.prod.yml down
                TimeoutStartSec=300

                [Install]
                WantedBy=multi-user.target
                UNIT
                EOF
                ,
                "systemctl daemon-reload"
              ]
            }
          }
        ]
      },
      {
        name = "validate"
        steps = [
          {
            name   = "VerifyDockerAndCompose"
            action = "ExecuteBash"
            inputs = {
              commands = [
                "docker --version",
                "docker compose version",
                "/usr/local/bin/aws --version",
                "test -f /etc/systemd/system/veridox-compose.service"
              ]
            }
          }
        ]
      }
    ]
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_imagebuilder_image_recipe" "golden" {
  name         = "${var.project_name}-golden-recipe"
  parent_image = data.aws_ssm_parameter.al2_ami.value
  version      = var.recipe_version

  block_device_mapping {
    device_name = "/dev/xvda"

    ebs {
      delete_on_termination = true
      encrypted             = true
      volume_size           = 30
      volume_type           = "gp3"
    }
  }

  component {
    component_arn = aws_imagebuilder_component.docker_runtime.arn
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_imagebuilder_infrastructure_configuration" "golden" {
  name                          = "${var.project_name}-imagebuilder-infra"
  instance_profile_name         = aws_iam_instance_profile.imagebuilder.name
  instance_types                = [var.builder_instance_type]
  subnet_id                     = var.subnet_id
  security_group_ids            = [aws_security_group.imagebuilder.id]
  terminate_instance_on_failure = true

  depends_on = [
    aws_iam_role_policy_attachment.imagebuilder_core,
    aws_iam_role_policy_attachment.imagebuilder_ssm
  ]
}

resource "aws_imagebuilder_distribution_configuration" "golden" {
  name = "${var.project_name}-golden-distribution"

  distribution {
    region = var.aws_region

    ami_distribution_configuration {
      name = "${var.project_name}-golden-ami-{{ imagebuilder:buildDate }}"

      ami_tags = {
        Name      = "${var.project_name}-golden-ami"
        ManagedBy = "Terraform"
      }
    }
  }
}

resource "aws_imagebuilder_image" "golden" {
  image_recipe_arn                 = aws_imagebuilder_image_recipe.golden.arn
  infrastructure_configuration_arn = aws_imagebuilder_infrastructure_configuration.golden.arn
  distribution_configuration_arn   = aws_imagebuilder_distribution_configuration.golden.arn

  depends_on = [
    aws_vpc_security_group_ingress_rule.imagebuilder_to_ssm_endpoint,
    aws_vpc_security_group_egress_rule.imagebuilder_to_ssm_endpoint,
    aws_iam_role_policy_attachment.imagebuilder_core,
    aws_iam_role_policy_attachment.imagebuilder_ssm
  ]

  timeouts {
    create = "60m"
  }
}

resource "aws_imagebuilder_image_pipeline" "golden" {
  name                             = "${var.project_name}-golden-pipeline"
  image_recipe_arn                 = aws_imagebuilder_image_recipe.golden.arn
  infrastructure_configuration_arn = aws_imagebuilder_infrastructure_configuration.golden.arn
  distribution_configuration_arn   = aws_imagebuilder_distribution_configuration.golden.arn
  status                           = "ENABLED"

  schedule {
    schedule_expression                = "cron(0 2 ? * SUN *)"
    pipeline_execution_start_condition = "EXPRESSION_MATCH_ONLY"
  }
}
