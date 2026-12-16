# Example: Lambda Java con SnapStart, alias y permiso de API Gateway sobre el alias
module "lambda_authorizer" {
  source = "../"

  client      = "pragma"
  project     = "sopp"
  environment = "dev"

  lambda_functions = {
    authorizer = {
      description = "Lambda authorizer compartido"
      type        = "s3"
      runtime     = "java21"
      handler     = "co.pragma.Handler::handleRequest"
      memory_size = 1024
      timeout     = 10

      architectures = ["arm64"]

      s3_bucket        = "pragma-sopp-dev-artifacts"
      s3_key           = "authorizer/authorizer.zip"
      source_code_hash = "base64-sha256-del-zip"

      # SnapStart exige versiones publicadas
      publish_version = true
      snap_start = {
        apply_on = "PublishedVersions"
      }

      # Alias que siempre apunta a la versión publicada en este apply
      aliases = {
        live = {
          description = "Version activa"
        }
      }

      # Permiso para que API Gateway invoque el alias (no $LATEST)
      permissions = [
        {
          statement_id = "AllowApiGatewayInvoke"
          action       = "lambda:InvokeFunction"
          principal    = "apigateway.amazonaws.com"
          source_arn   = "arn:aws:execute-api:us-east-1:123456789012:*/authorizers/*"
          qualifier    = "live"
        }
      ]

      lambda_iam_role_arn = "arn:aws:iam::123456789012:role/pragma-sopp-dev-role-authorizer"
    }
  }
}

# Use este valor como authorizer_uri en API Gateway:
output "authorizer_alias_invoke_arn" {
  description = "Invoke ARN del alias live del authorizer"
  value       = module.lambda_authorizer.lambda_aliases["authorizer-live"].invoke_arn
}
