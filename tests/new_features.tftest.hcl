# Funcionalidad nueva: reserved_concurrent_executions por función y clave estable (key) en permisos.

mock_provider "aws" {
  alias = "project"
}

mock_provider "archive" {}

variables {
  client      = "acme"
  project     = "demo"
  environment = "dev"

  lambda_functions = {
    # Caso "despachador": concurrencia reservada en 1 para serializar ejecuciones
    dispatcher_dir = {
      type                           = "directory"
      handler                        = "index.handler"
      runtime                        = "nodejs22.x"
      source_path                    = "./tests/fixtures/src"
      lambda_iam_role_arn            = "arn:aws:iam::000000000000:role/test"
      reserved_concurrent_executions = 1
      permissions = [
        { key = "events", principal = "events.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "EventsInvoke" },
        { principal = "sqs.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "SqsInvoke" },
        { key = "api", principal = "apigateway.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "ApiInvoke" },
      ]
    }
    dispatcher_s3 = {
      type                           = "s3"
      handler                        = "index.handler"
      runtime                        = "nodejs22.x"
      s3_bucket                      = "bucket"
      s3_key                         = "fn.zip"
      source_code_hash               = "abc"
      lambda_iam_role_arn            = "arn:aws:iam::000000000000:role/test"
      reserved_concurrent_executions = 0
    }
    dispatcher_ecr = {
      type                           = "ecr"
      image_uri                      = "000000000000.dkr.ecr.us-east-1.amazonaws.com/img:latest"
      lambda_iam_role_arn            = "arn:aws:iam::000000000000:role/test"
      reserved_concurrent_executions = 5
    }
    plain_dir = {
      type                = "directory"
      handler             = "index.handler"
      runtime             = "nodejs22.x"
      source_path         = "./tests/fixtures/src"
      lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
    }
  }
}

run "concurrencia_reservada_en_todos_los_tipos" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  assert {
    condition     = aws_lambda_function.directory_functions["dispatcher_dir"].reserved_concurrent_executions == 1
    error_message = "directory: debe aplicar reserved_concurrent_executions = 1"
  }
  assert {
    condition     = aws_lambda_function.s3_functions["dispatcher_s3"].reserved_concurrent_executions == 0
    error_message = "s3: debe aplicar reserved_concurrent_executions = 0"
  }
  assert {
    condition     = aws_lambda_function.ecr_functions["dispatcher_ecr"].reserved_concurrent_executions == 5
    error_message = "ecr: debe aplicar reserved_concurrent_executions = 5"
  }
  assert {
    condition     = aws_lambda_function.directory_functions["plain_dir"].reserved_concurrent_executions == null
    error_message = "Una función sin el campo debe quedar sin setear"
  }
}

run "claves_estables_y_posicionales_conviven" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  assert {
    condition     = keys(aws_lambda_permission.permissions) == ["dispatcher_dir-1", "dispatcher_dir-api", "dispatcher_dir-events"]
    error_message = "Con key la clave es {funcion}-{key}; sin key sigue siendo la posicional {funcion}-{indice}"
  }
  assert {
    condition     = aws_lambda_permission.permissions["dispatcher_dir-api"].statement_id == "ApiInvoke"
    error_message = "statement_id explícito debe respetarse tal cual"
  }
}

run "key_numerica_rechazada" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  variables {
    lambda_functions = {
      f = {
        type                = "s3"
        handler             = "index.handler"
        runtime             = "nodejs22.x"
        lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
        permissions         = [{ key = "0", principal = "sqs.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "S" }]
      }
    }
  }

  expect_failures = [var.lambda_functions]
}

run "key_duplicada_rechazada" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  variables {
    lambda_functions = {
      f = {
        type                = "s3"
        handler             = "index.handler"
        runtime             = "nodejs22.x"
        lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
        permissions = [
          { key = "a", principal = "sqs.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "S1" },
          { key = "a", principal = "events.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "S2" },
        ]
      }
    }
  }

  expect_failures = [var.lambda_functions]
}

run "concurrencia_invalida_rechazada" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  variables {
    lambda_functions = {
      f = {
        type                           = "s3"
        handler                        = "index.handler"
        runtime                        = "nodejs22.x"
        lambda_iam_role_arn            = "arn:aws:iam::000000000000:role/test"
        reserved_concurrent_executions = -2
      }
    }
  }

  expect_failures = [var.lambda_functions]
}

run "colision_entre_funciones_rechazada" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  # La función "a" con key "b-0" produce "a-b-0", igual que el permiso posicional 0 de la función "a-b"
  variables {
    lambda_functions = {
      a = {
        type                = "s3"
        handler             = "index.handler"
        runtime             = "nodejs22.x"
        lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
        permissions         = [{ key = "b-0", principal = "sqs.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "S1" }]
      }
      "a-b" = {
        type                = "s3"
        handler             = "index.handler"
        runtime             = "nodejs22.x"
        lambda_iam_role_arn = "arn:aws:iam::000000000000:role/test"
        permissions         = [{ principal = "events.amazonaws.com", action = "lambda:InvokeFunction", statement_id = "S2" }]
      }
    }
  }

  expect_failures = [var.lambda_functions]
}

run "concurrencia_sin_reserva_explicita_aceptada" {
  command = plan

  providers = {
    aws.project = aws.project
  }

  variables {
    lambda_functions = {
      f = {
        type                           = "s3"
        handler                        = "index.handler"
        runtime                        = "nodejs22.x"
        lambda_iam_role_arn            = "arn:aws:iam::000000000000:role/test"
        reserved_concurrent_executions = -1
      }
    }
  }

  assert {
    condition     = aws_lambda_function.s3_functions["f"].reserved_concurrent_executions == -1
    error_message = "reserved_concurrent_executions = -1 debe aceptarse y aplicarse tal cual"
  }
}
