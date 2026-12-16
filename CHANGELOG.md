# Changelog

## [1.1.0] - 2026-12-16
### Añadido
- `snap_start` opcional por función (`type` = `directory` o `s3`). Requiere `publish_version = true`.
- `aliases` opcional por función (`map`), recurso `aws_lambda_alias`. Sin `function_version` apunta a la versión publicada en el apply.
- `qualifier` opcional en `permissions` para otorgar permisos sobre un alias.
- Output `lambda_aliases` (arn, invoke_arn, name, function_version) y `total_aliases` en `summary`.
- Validaciones para `snap_start`, `aliases` y `qualifier`.
- Ejemplo `sample/snapstart-alias-example.tf`.

### Compatibilidad
- Cambio compatible hacia atrás: los nuevos campos son opcionales y por defecto no crean recursos.

## [1.0.1]
- Versión previa (arquitecturas, ephemeral storage, imagen ECR).

## [1.0.0]
- Versión inicial.
