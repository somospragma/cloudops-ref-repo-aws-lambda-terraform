# Retrocompatibilidad: configuración que NO usa campos nuevos (reserved_concurrent_executions, key en permisos).
# Los valores esperados son literales calculados leyendo el código de v1.0.1 (upstream/main); este mismo archivo
# debe pasar sin cambios contra v1.0.1 y contra esta versión.

mock_provider "aws" {
  alias = "project"
}

mock_provider "archive" {}

variables {
  client      = "acme"
  project     = "demo"
  environment = "dev"

  lambda_functions = {
    dir_fn = {
      type                = "directory"
      handler             = "index.handler"
      runtime             = "nodejs22.x"
      source_path         = "./tests/fixtures/src"
      lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
      permissions = [
        { principal = "apigateway.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "ApiInvoke" },
        { principal = "events.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "EventsInvoke", source_arn = "arn:aws:events:us-east-1:000000000000:rule/r" },
      ]
    }
    s3_fn = {
      type                = "s3"
      handler             = "index.handler"
      runtime             = "nodejs22.x"
      s3_bucket           = "bucket"
      s3_key              = "fn.zip"
      source_code_hash    = "abc"
      lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
      permissions = [
        { principal = "sqs.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "SqsInvoke" },
      ]
    }
    ecr_fn = {
      type                = "ecr"
      image_uri           = "000000000000.dkr.ecr.us-east-1.amazonaws.com/img:latest"
      lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
    }
  }
}

run "claves_nombres_y_concurrencia_sin_cambios" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  assert {
    condition     = keys(aws_lambda_function.directory_functions) == ["dir_fn"]
    error_message = "Clave de directory_functions distinta a v1.0.1"
  }
  assert {
    condition     = keys(aws_lambda_function.s3_functions) == ["s3_fn"]
    error_message = "Clave de s3_functions distinta a v1.0.1"
  }
  assert {
    condition     = keys(aws_lambda_function.ecr_functions) == ["ecr_fn"]
    error_message = "Clave de ecr_functions distinta a v1.0.1"
  }

  assert {
    condition     = aws_lambda_function.directory_functions["dir_fn"].function_name == "acme-demo-dev-lambda-dir_fn"
    error_message = "Nombre físico directory distinto a v1.0.1"
  }
  assert {
    condition     = aws_lambda_function.s3_functions["s3_fn"].function_name == "acme-demo-dev-lambda-s3_fn"
    error_message = "Nombre físico s3 distinto a v1.0.1"
  }
  assert {
    condition     = aws_lambda_function.ecr_functions["ecr_fn"].function_name == "acme-demo-dev-lambda-ecr_fn"
    error_message = "Nombre físico ecr distinto a v1.0.1"
  }

  assert {
    condition     = aws_lambda_function.directory_functions["dir_fn"].reserved_concurrent_executions == null
    error_message = "directory: reserved_concurrent_executions debe quedar sin setear"
  }
  assert {
    condition     = aws_lambda_function.s3_functions["s3_fn"].reserved_concurrent_executions == null
    error_message = "s3: reserved_concurrent_executions debe quedar sin setear"
  }
  assert {
    condition     = aws_lambda_function.ecr_functions["ecr_fn"].reserved_concurrent_executions == null
    error_message = "ecr: reserved_concurrent_executions debe quedar sin setear"
  }

  assert {
    condition     = keys(aws_cloudwatch_log_group.lambda_logs) == ["dir_fn", "ecr_fn", "s3_fn"]
    error_message = "Claves de log groups distintas a v1.0.1"
  }
}

run "permisos_con_claves_posicionales" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  assert {
    condition     = keys(aws_lambda_permission.permissions) == ["dir_fn-0", "dir_fn-1", "s3_fn-0"]
    error_message = "Las claves de aws_lambda_permission deben seguir siendo {funcion}-{indice}"
  }
  assert {
    condition     = aws_lambda_permission.permissions["dir_fn-0"].statement_id == "ApiInvoke"
    error_message = "statement_id explícito debe respetarse tal cual"
  }
  assert {
    condition     = aws_lambda_permission.permissions["dir_fn-1"].statement_id == "EventsInvoke"
    error_message = "statement_id explícito debe respetarse tal cual"
  }
  assert {
    condition     = aws_lambda_permission.permissions["s3_fn-0"].statement_id == "SqsInvoke"
    error_message = "statement_id explícito debe respetarse tal cual"
  }
}

run "claves_posicionales_con_prefijos_y_dos_digitos" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  variables {
    lambda_functions = {
      api = {
        type                = "s3"
        handler             = "index.handler"
        runtime             = "nodejs22.x"
        lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
        permissions = [
          for i in range(11) : {
            principal    = "sqs.amazonaws.com"
            action       = "lambda:InvokeFunction"
            statement_id = "S${i}"
          }
        ]
      }
      "api-1" = {
        type                = "s3"
        handler             = "index.handler"
        runtime             = "nodejs22.x"
        lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
        permissions = [
          { principal = "sqs.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "A" },
          { principal = "events.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "B" },
        ]
      }
      "api-1-0" = {
        type                = "s3"
        handler             = "index.handler"
        runtime             = "nodejs22.x"
        lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
        permissions         = null
      }
    }
  }

  assert {
    condition = keys(aws_lambda_permission.permissions) == [
      "api-0", "api-1", "api-1-0", "api-1-1", "api-10", "api-2", "api-3", "api-4", "api-5", "api-6", "api-7", "api-8", "api-9"
    ]
    error_message = "Las claves posicionales deben seguir siendo {funcion}-{indice}, sin colisiones entre funciones con '-' en su clave"
  }
}

run "mapa_de_funciones_vacio" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  variables {
    lambda_functions = {}
  }

  assert {
    condition     = length(aws_lambda_permission.permissions) == 0
    error_message = "Sin funciones no debe planificarse ningún permiso"
  }
}
