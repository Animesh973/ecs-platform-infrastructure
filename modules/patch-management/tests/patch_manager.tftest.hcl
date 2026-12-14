mock_provider "aws" {}

run "patch_manager_is_configured" {
  command = plan

  variables {
    project_name = "veridox"
  }

  assert {
    condition     = aws_ssm_patch_baseline.amazon_linux.operating_system == "AMAZON_LINUX_2"
    error_message = "The patch baseline must target Amazon Linux 2."
  }

  assert {
    condition     = aws_ssm_maintenance_window.patch.schedule == "cron(0 3 ? * SUN *)"
    error_message = "The patch maintenance window must run weekly."
  }

  assert {
    condition     = aws_ssm_patch_group.this.patch_group == "veridox-patch-group"
    error_message = "The patch group must be veridox-patch-group."
  }
}
