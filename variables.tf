###########################################
#            Lambda Unified Module        #
###########################################

variable "lambda_functions" {
  description = "Map of Lambda functions to create"
  type = map(object({
    # Function Configuration
    description = optional(string, "Lambda function")
    handler     = optional(string, "") # Opcional para contenedores
    runtime     = optional(string, "") # Opcional para contenedores
    memory_size = optional(number, 128)
    timeout     = optional(number, 30)

    # Architecture Configuration (null = AWS default: x86_64)
    architectures = optional(list(string), null)
    
    # Source Configuration - Tipo: directory, s3, o ecr
    type = string
    
    # Para type = "directory"
    source_path = optional(string, "")
    
    # Para type = "s3" 
    s3_bucket        = optional(string, "")
    s3_key           = optional(string, "")
    source_code_hash = optional(string, "")
    
    # Para type = "ecr"
    image_uri = optional(string, "")
    image_config = optional(object({
      entry_point       = optional(list(string), [])
      command           = optional(list(string), [])
      working_directory = optional(string, "")
    }), null)
    
    # Environment Variables
    environment_variables = optional(map(string), {})
    
    # Layers Configuration - ARNs de layers externos
    layer_arns = optional(list(string), [])
    
    # Permissions Configuration
    permissions = optional(list(object({
      principal    = string
      action       = string
      statement_id = string
      source_arn   = optional(string)
      # Clave estable del for_each (opcional). Si es null se usa el índice posicional.
      key = optional(string)
    })), [])
    
    # External Dependencies
    lambda_iam_role_arn = string
    lambda_kms_key_arn  = optional(string)
    
    # VPC Configuration
    vpc_config = optional(object({
      subnet_ids         = list(string)
      security_group_ids = list(string)
    }))

    # Ephemeral Storage Configuration (512 MB if null, Range: 512-10240 MB)
    ephemeral_storage = optional(number, null)
    
    # Reserved Concurrency (null = no se envía el atributo; el provider aplica su default -1, sin reserva)
    reserved_concurrent_executions = optional(number, null)

    # CloudWatch Configuration
    log_retention_days = optional(number, 14)
    
    # Versioning Configuration
    publish_version = optional(bool, false)
    
    # Function URL Configuration
    function_url = optional(object({
      authorization_type = optional(string, "AWS_IAM")
      cors = optional(object({
        allow_credentials = optional(bool, false)
        allow_headers     = optional(list(string), ["date", "keep-alive"])
        allow_methods     = optional(list(string), ["*"])
        allow_origins     = optional(list(string), ["*"])
        expose_headers    = optional(list(string), ["date", "keep-alive"])
        max_age          = optional(number, 86400)
      }))
    }))
    
    # Etiquetas específicas de la función Lambda
    additional_tags = optional(map(string), {})
  }))
  
  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : contains(["directory", "s3", "ecr"], v.type)
    ])
    error_message = "Lambda function type must be one of: directory, s3, ecr"
  }

  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : (
        v.type == "ecr" ? v.image_uri != "" : true
      )
    ])
    error_message = "When type is 'ecr', image_uri must be provided"
  }
  
  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : (
        v.type != "ecr" ? (v.handler != "" && v.runtime != "") : true
      )
    ])
    error_message = "When type is 'directory' or 's3', handler and runtime are required"
  }

  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : (
        v.architectures != null ? alltrue([
          for arch in v.architectures : contains(["x86_64", "arm64"], arch)
        ]) : true
      )
    ])
    error_message = "Architectures must be either 'x86_64' or 'arm64'"
  }

  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : (
        v.ephemeral_storage != null ? (v.ephemeral_storage >= 512 && v.ephemeral_storage <= 10240) : true
      )
    ])
    error_message = "Ephemeral storage must be between 512 and 10240 MB"
  }
  
  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : v.memory_size >= 128 && v.memory_size <= 10240
    ])
    error_message = "Memory size must be between 128 and 10240 MB"
  }
  
  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : v.timeout >= 1 && v.timeout <= 900
    ])
    error_message = "Timeout must be between 1 and 900 seconds (15 minutes)"
  }

  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : (
        v.reserved_concurrent_executions != null ? v.reserved_concurrent_executions >= -1 : true
      )
    ])
    error_message = "reserved_concurrent_executions must be null, -1 (unreserved) or a number >= 0"
  }

  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : alltrue([
        for p in v.permissions : p.key != null ? can(regex("^[A-Za-z0-9_-]*[A-Za-z_-][A-Za-z0-9_-]*$", p.key)) : true
      ])
    ])
    error_message = "Permission key must contain only letters, numbers, '_' or '-' and cannot be purely numeric (numeric keys are reserved for positional keys)"
  }

  validation {
    condition = length(flatten([
      for fk, f in var.lambda_functions : [
        for idx, p in f.permissions : p.key != null ? "${fk}-${p.key}" : "${fk}-${idx}"
      ]
      ])) == length(distinct(flatten([
        for fk, f in var.lambda_functions : [
          for idx, p in f.permissions : p.key != null ? "${fk}-${p.key}" : "${fk}-${idx}"
        ]
    ])))
    error_message = "Permission keys must be unique: '{function}-{key}' collides with another permission key (check keys containing '-' and function names containing '-')"
  }

  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : contains([
        1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653
      ], v.log_retention_days)
    ])
    error_message = "Log retention days must be one of the valid CloudWatch values: 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653"
  }
}

# Compile_layers ahora se maneja por layer individual en la configuración de cada layer

###########################################
#       Sistema de Etiquetado             #
###########################################

variable "client" {
  description = "Client name for resource naming and tagging"
  type        = string
}

variable "project" {
  description = "Project name for resource naming and tagging"
  type        = string
}

variable "environment" {
  description = "Environment name for resource naming and tagging"
  type        = string
  validation {
    condition     = contains(["dev", "qa", "pdn", "prod"], var.environment)
    error_message = "El entorno debe ser uno de: dev, qa, pdn, prod."
  }
}

###########################################
#       CloudWatch Configuration          #
###########################################

# variable "log_retention_days" {
#   description = "CloudWatch log retention in days"
#   type        = number
#   default     = 14
  
#   validation {
#     condition = contains([
#       1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653
#     ], var.log_retention_days)
#     error_message = "Log retention days must be one of the valid CloudWatch values: 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653"
#   }
# }