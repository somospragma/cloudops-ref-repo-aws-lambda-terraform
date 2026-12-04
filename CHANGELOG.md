# Changelog

Todos los cambios notables de este módulo se documentan en este archivo.

El formato se basa en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y el proyecto sigue [Versionado Semántico](https://semver.org/lang/es/).

## [1.1.0] - Propuesto

### Agregado
- `reserved_concurrent_executions` opcional por función (default `null`), disponible en los tipos `directory`, `s3` y `ecr`. Validación: `null`, `-1` o `>= 0`.
- Campo `key` opcional en cada elemento de `permissions` para obtener una clave estable en el `for_each` de `aws_lambda_permission` (`{función}-{key}`). Validaciones: caracteres permitidos, no puramente numérico y único por función.
- Tests `terraform test` con `mock_provider` en `tests/` (retrocompatibilidad y funcionalidad nueva).
- Documentación en README (concurrencia reservada, claves de permisos, ejemplo).

### Compatibilidad
- Sin cambios para consumidores existentes: ambos campos son opcionales y su default reproduce el comportamiento anterior.
- `reserved_concurrent_executions = null` no se envía al provider, que mantiene su default (`-1`, sin reserva) en todas las versiones desde la `4.31.0`; no genera diferencias en el plan de funciones existentes.
- Sin `key`, la clave de cada permiso sigue siendo la posicional `{función}-{índice}`; no hay recreación de permisos. `statement_id` se sigue usando tal cual.
- No se modifican `required_version` ni la versión mínima del provider (`>= 4.31.0`).

### No incluido
- Protección contra bucles recursivos (`aws_lambda_function_recursion_config`): el recurso requiere un provider AWS 5.x más reciente que el piso `>= 4.31.0` del módulo; incluirlo obligaría a subir ese piso, por lo que queda fuera de esta versión.

## [1.0.1]

- Se eliminan los wrappers `try` de los outputs para evitar su recreación en aplicaciones sucesivas.

## [1.0.0]

- Versiones iniciales del módulo (historial previo a este CHANGELOG).
