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
      qualifier    = optional(string) # Nombre de un alias definido en aliases (opcional)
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
    
    # CloudWatch Configuration
    log_retention_days = optional(number, 14)
    
    # Versioning Configuration
    publish_version = optional(bool, false)

    # SnapStart Configuration (null = disabled). Solo type = "directory" o "s3".
    # Requiere publish_version = true y un runtime compatible (Java 11+, Python 3.12+, .NET 8+)
    snap_start = optional(object({
      apply_on = optional(string, "PublishedVersions")
    }), null)

    # Aliases Configuration (map clave => alias). El nombre del alias es la clave.
    # function_version = null apunta a la versión publicada en este apply (requiere publish_version = true)
    aliases = optional(map(object({
      description                = optional(string, "Managed by Terraform")
      function_version           = optional(string, null)
      additional_version_weights = optional(map(number), {})
    })), {})
    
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
      for k, v in var.lambda_functions : (
        v.snap_start != null ? (
          contains(["directory", "s3"], v.type) &&
          v.publish_version &&
          v.snap_start.apply_on == "PublishedVersions"
        ) : true
      )
    ])
    error_message = "snap_start solo aplica a type 'directory' o 's3', requiere publish_version = true y apply_on = 'PublishedVersions'"
  }

  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : (
        length(v.aliases) > 0 ? (v.publish_version || alltrue([
          for a_key, a in v.aliases : a.function_version != null
        ])) : true
      )
    ])
    error_message = "Los aliases sin function_version requieren publish_version = true"
  }

  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : alltrue([
        for p in v.permissions : p.qualifier == null ? true : contains(keys(v.aliases), p.qualifier)
      ])
    ])
    error_message = "El qualifier de un permiso debe ser la clave de un alias definido en aliases de la misma función"
  }

  validation {
    condition = alltrue([
      for k, v in var.lambda_functions : alltrue([
        for a_key, a in v.aliases : can(regex("^[a-zA-Z0-9-_]+$", a_key)) && !can(regex("^[0-9]+$", a_key))
      ])
    ])
    error_message = "El nombre del alias solo admite letras, números, guion y guion bajo, y no puede ser solo numérico"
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