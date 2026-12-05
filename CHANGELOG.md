# Changelog

Todos los cambios notables de este módulo se documentan en este archivo.

El formato se basa en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y el proyecto sigue [Versionado Semántico](https://semver.org/lang/es/).

## [1.1.0] - Propuesto

### Agregado
- `reserved_concurrent_executions` opcional por función (default `null`), disponible en los tipos `directory`, `s3` y `ecr`. Validación: `null`, `-1` o `>= 0`.
- Campo `key` opcional en cada elemento de `permissions` para obtener una clave estable en el `for_each` de `aws_lambda_permission` (`{función}-{key}`). Validaciones: caracteres permitidos, no puramente numérico y clave final `{función}-{key}` única entre todas las funciones (validación global).
- Tests `terraform test` con `mock_provider` en `tests/` (retrocompatibilidad y funcionalidad nueva).
- Documentación en README (concurrencia reservada, claves de permisos, ejemplo).

### Compatibilidad
- Sin cambios para consumidores existentes: ambos campos son opcionales y su default reproduce el comportamiento anterior.
- `reserved_concurrent_executions = null` equivale a no declarar el atributo: el provider aplica su default `-1` (sin reserva) en todas las versiones desde la `4.31.0`, igual que antes de este cambio. Si una función tiene concurrencia reservada configurada fuera de Terraform, el plan la lleva a `-1` (la elimina); eso ya ocurría en la versión anterior.
- Terraform descartaba sin aviso los atributos no declarados en el tipo del objeto: quien ya pasara `reserved_concurrent_executions` o `key` en sus objetos (sin efecto hasta ahora) verá que se aplican (o que `key` se valida).
- Sin `key`, la clave de cada permiso sigue siendo la posicional `{función}-{índice}`; no hay recreación de permisos. `statement_id` se sigue usando tal cual.
- No se modifican `required_version` ni la versión mínima del provider (`>= 4.31.0`).

### No incluido
- Protección contra bucles recursivos (`aws_lambda_function_recursion_config`): el recurso requiere un provider AWS 5.x más reciente que el piso `>= 4.31.0` del módulo; incluirlo obligaría a subir ese piso, por lo que queda fuera de esta versión.

## [1.0.1]

- Se eliminan los wrappers `try` de los outputs para evitar su recreación en aplicaciones sucesivas.
- Soporte de `architectures`, `ephemeral_storage` e `image_config` (ECR) con validaciones.

## [1.0.0]

- Versiones iniciales del módulo (historial previo a este CHANGELOG).
