###########################################
################ Outputs ##################
###########################################

###########################################
############ Lambda Functions #############
###########################################

output "lambda_functions" {
  description = "Complete information about all Lambda functions created"
  value = {
    for k, v in local.all_lambda_functions : k => {
      arn                = v.arn
      function_name      = v.function_name
      invoke_arn         = v.invoke_arn
      qualified_arn      = v.qualified_arn
      version           = v.version
      last_modified     = v.last_modified
      source_code_hash  = v.source_code_hash
      source_code_size  = v.source_code_size
      log_group_arn     = aws_cloudwatch_log_group.lambda_logs[k].arn
      log_group_name    = aws_cloudwatch_log_group.lambda_logs[k].name
      source_type       = var.lambda_functions[k].type
      function_url      = try(aws_lambda_function_url.function_urls[k].function_url, null)
    }
  }
}

output "lambda_function_arns" {
  description = "Map of function configuration keys to their AWS Lambda Function ARNs"
  value = {
    for k, v in local.all_lambda_functions : k => v.arn
  }
}

output "lambda_function_names" {
  description = "Names of all Lambda functions"
  value = {
    for k, v in local.all_lambda_functions : k => v.function_name
  }
}

output "lambda_invoke_arns" {
  description = "Invoke ARNs for API Gateway integration"
  value = {
    for k, v in local.all_lambda_functions : k => v.invoke_arn
  }
}

###########################################
########## CloudWatch Logs ################
###########################################

output "lambda_log_groups" {
  description = "CloudWatch Log Groups for Lambda functions"
  value = {
    for k, v in aws_cloudwatch_log_group.lambda_logs : k => {
      arn  = v.arn
      name = v.name
    }
  }
}

output "lambda_log_group_arns" {
  description = "ARNs of CloudWatch Log Groups"
  value = {
    for k, v in aws_cloudwatch_log_group.lambda_logs : k => v.arn
  }
}

###########################################
############## Permissions ################
###########################################

output "lambda_permissions" {
  description = "Lambda permissions created"
  value = {
    for k, v in aws_lambda_permission.permissions : k => {
      statement_id  = v.statement_id
      action        = v.action
      function_name = v.function_name
      principal     = v.principal
      source_arn    = v.source_arn
    }
  }
}

###########################################
################ Aliases ##################
###########################################

output "lambda_aliases" {
  description = "Lambda aliases created, keyed by {function_key}-{alias_name}. invoke_arn is the one to use in API Gateway authorizer/integration URIs"
  value = {
    for k, v in aws_lambda_alias.aliases : k => {
      arn              = v.arn
      invoke_arn       = v.invoke_arn
      name             = v.name
      function_version = v.function_version
    }
  }
}

###########################################
########## Summary Information ############
###########################################

output "summary" {
  description = "Summary of resources created by this module"
  value = {
    total_functions = length(local.all_lambda_functions)
    total_log_groups = length(aws_cloudwatch_log_group.lambda_logs)
    total_permissions = length(aws_lambda_permission.permissions)
    total_function_urls = length(aws_lambda_function_url.function_urls)
    total_aliases = length(aws_lambda_alias.aliases)
    function_names  = values(local.all_lambda_functions)[*].function_name
    directory_functions = keys(aws_lambda_function.directory_functions)
    s3_functions = keys(aws_lambda_function.s3_functions)
    ecr_functions = keys(aws_lambda_function.ecr_functions)
    function_urls = keys(aws_lambda_function_url.function_urls)
  }
}

###########################################
########## Function URLs ##################
###########################################

output "lambda_function_urls" {
  description = "Lambda Function URLs"
  value = {
    for k, v in aws_lambda_function_url.function_urls : k => {
      function_url = v.function_url
      url_id      = v.url_id
      #creation_time = v.creation_time
    }
  }
}
