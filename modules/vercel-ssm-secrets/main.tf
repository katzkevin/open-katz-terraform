# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
terraform {
  required_version = ">= 1.13"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
    vercel = {
      # Needs value_wo. Tested with 4.8.
      source  = "vercel/vercel"
      version = ">= 4.8, < 5.0"
    }
  }
}

locals {
  # Deliberately invalid: the postcondition below refuses to send it to Vercel.
  placeholder = "PLACEHOLDER"
}

# Terraform owns the parameter, not its value. The value is written out of
# band and never enters state: value_wo is write-only, and the AWS provider
# leaves `value` null for write-only parameters.
resource "aws_ssm_parameter" "handle" {
  for_each = var.secrets

  name             = each.value
  type             = "SecureString"
  value_wo         = local.placeholder
  value_wo_version = 1
  description      = "Vercel environment variable ${each.key}. Value managed out of band."

  lifecycle {
    # description is ignored too: on any in-place update the AWS provider
    # resends the value from state, which is empty for a write-only parameter.
    ignore_changes = [description, value_wo, value_wo_version]

    # An imported parameter is not write-only in state: the provider stores
    # its decrypted value on every refresh. Refuse it however it got here.
    postcondition {
      condition     = self.has_value_wo
      error_message = "SSM parameter ${each.value} is not write-only in state, so state holds its value. See \"Adopting existing secrets\" in the module README."
    }
  }
}

ephemeral "aws_ssm_parameter" "secret" {
  for_each = var.secrets

  arn = aws_ssm_parameter.handle[each.key].arn

  lifecycle {
    postcondition {
      condition     = self.value != local.placeholder
      error_message = "Write the real value to SSM parameter ${each.value} before applying; it still holds the placeholder."
    }
  }
}

resource "vercel_project_environment_variable" "secret" {
  for_each = var.secrets

  project_id = var.project_id
  team_id    = var.vercel_team_id
  target     = ["production"]
  key        = each.key
  value_wo   = ephemeral.aws_ssm_parameter.secret[each.key].value
  sensitive  = true

  # The Vercel provider sends value_wo only on create and on an in-place
  # update. The parameter version changes on every out-of-band write, so
  # carrying it here is what makes a rotated secret reach Vercel.
  comment = "SSM ${each.value} v${aws_ssm_parameter.handle[each.key].version}"
}
