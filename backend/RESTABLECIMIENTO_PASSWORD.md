# Sistema de Restablecimiento de Contraseña - PlantIQ

## Descripción

Se ha implementado un sistema seguro de restablecimiento de contraseña que utiliza tokens aleatorios temporales enviados por email.

## Funcionalidades Implementadas

### 1. Modelo PasswordResetToken

- **Ubicación**: `irrigation/models.py`
- **Características**:
  - Genera tokens aleatorios de 32 caracteres usando caracteres alfanuméricos
  - Tokens válidos por 1 hora
  - Se elimina automáticamente tokens previos no usados del mismo usuario
  - Control de estado (usado/no usado)

### 2. Endpoints Nuevos

#### Solicitar Restablecimiento
- **URL**: `/solicitar-restablecimiento/`
- **Método**: POST
- **Permisos**: AllowAny (público)
- **Parámetros**:
  ```json
  {
    "email": "usuario@ejemplo.com"
  }
  ```
- **Respuesta exitosa**:
  ```json
  {
    "mensaje": "Si el email existe, se ha enviado un correo con instrucciones"
  }
  ```
- **Funcionalidad**:
  - Valida que el email existe
  - Genera un token aleatorio
  - Elimina tokens previos no usados
  - Envía email con el token
  - Por seguridad, no revela si el email existe o no

#### Procesar Restablecimiento
- **URL**: `/procesar-restablecimiento/`
- **Métodos**: GET y POST
- **Permisos**: AllowAny (público)

**Método GET** (para validar token desde enlace del email):
- **Parámetros URL**: `?token=AbCdEf1234567890AbCdEf1234567890`
- **Respuesta exitosa**:
  ```json
  {
    "mensaje": "Token válido. Puedes proceder a cambiar tu contraseña.",
    "token": "AbCdEf1234567890AbCdEf1234567890",
    "email": "usuario@ejemplo.com",
    "expiracion": "2024-01-01T15:00:00Z"
  }
  ```

**Método POST** (para cambiar la contraseña):
- **Parámetros** (token puede venir en body o URL):
  ```json
  {
    "token": "AbCdEf1234567890AbCdEf1234567890",
    "nueva_password": "nuevaContraseña123"
  }
  ```
  O con token en URL: `POST /procesar-restablecimiento/?token=AbCdEf1234567890AbCdEf1234567890`
- **Respuesta exitosa**:
  ```json
  {
    "mensaje": "Contraseña actualizada exitosamente"
  }
  ```
- **Validaciones**:
  - Token debe existir y ser válido
  - Token no debe estar expirado ni usado
  - Nueva contraseña mínimo 8 caracteres

### 3. Correcciones Realizadas

#### Vista de Login Limpiada
- **Archivo**: `irrigation/views.py`
- Se eliminó la lógica de restablecimiento de contraseña que estaba incorrectamente en el login
- Ahora el login solo maneja autenticación

#### Emails Mejorados
- **Email de solicitud**: 
  - Contiene el token como texto plano separado
  - Incluye URL completa con token integrado como parámetro
  - Proporciona ambas opciones para mayor flexibilidad
- **Email de confirmación**: Se envía cuando la contraseña es actualizada exitosamente
- **Configuración**: Utiliza la configuración Gmail existente

## Flujo de Uso

### Para el Usuario:
1. **Solicitar restablecimiento**: Envía POST a `/solicitar-restablecimiento/` con su email
2. **Revisar email**: Recibe un email con un token de 32 caracteres
3. **Restablecer contraseña**: Envía POST a `/procesar-restablecimiento/` con el token y nueva contraseña

### Para el Desarrollador Frontend:
1. Crear formulario para capturar email del usuario
2. Enviar request a endpoint de solicitud
3. Mostrar mensaje al usuario para que revise su email
4. Crear formulario para capturar token y nueva contraseña
5. Enviar request a endpoint de procesamiento
6. Mostrar confirmación de éxito

## Seguridad

- **Tokens aleatorios**: 32 caracteres alfanuméricos seguros
- **Tiempo limitado**: Válidos por solo 1 hora
- **Un solo uso**: Los tokens se marcan como usados después del restablecimiento
- **Limpieza automática**: Se eliminan tokens previos no usados
- **No revelación de emails**: No se confirma si un email existe en la BD
- **Validación de contraseñas**: Mínimo 8 caracteres requeridos

## Ejemplo del Email Enviado

```
Asunto: Restablecimiento de contraseña - PlantIQ

Hola Juan,

Has solicitado restablecer tu contraseña. Puedes usar cualquiera de las siguientes opciones:

🔗 OPCIÓN 1: Usar el enlace completo
http://localhost:8000/procesar-restablecimiento/?token=AbCdEf1234567890AbCdEf1234567890

🔑 OPCIÓN 2: Usar el token por separado
Token de restablecimiento: AbCdEf1234567890AbCdEf1234567890
URL del endpoint: http://localhost:8000/procesar-restablecimiento/

⏰ Este token es válido por 1 hora únicamente.

❌ Si no solicitaste este restablecimiento, puedes ignorar este correo.

Saludos,
Equipo PlantIQ
```

## Ejemplo de Uso con cURL

### Solicitar restablecimiento:
```bash
curl -X POST http://localhost:8000/solicitar-restablecimiento/ \
  -H "Content-Type: application/json" \
  -d '{"email": "usuario@ejemplo.com"}'
```

### Procesar restablecimiento:
```bash
curl -X POST http://localhost:8000/procesar-restablecimiento/ \
  -H "Content-Type: application/json" \
  -d '{
    "token": "AbCdEf1234567890AbCdEf1234567890",
    "nueva_password": "miNuevaContraseña123"
  }'
```

## Estructura de la Base de Datos

### Tabla `irrigation_passwordresettoken`
- `id`: Primary key
- `user_id`: Foreign key al usuario
- `token`: Token aleatorio de 32 caracteres (único)
- `creado`: Timestamp de creación
- `expiracion`: Timestamp de expiración (1 hora después)
- `usado`: Boolean que indica si el token fue usado

## Configuración de Email

El sistema utiliza la configuración existente de Gmail en `settings.py`:
```python
EMAIL_HOST = 'smtp.gmail.com'
EMAIL_PORT = 587
EMAIL_USE_TLS = True
EMAIL_HOST_USER = 'neider.ramirezdelgadillo@gmail.com'
EMAIL_HOST_PASSWORD = 'tczr kjsm qxua dabf'
DEFAULT_FROM_EMAIL = 'neider.ramirezdelgadillo@gmail.com'
```

## URLs Disponibles

Todas las URLs del sistema están disponibles en el endpoint raíz `/`:
- `solicitar_restablecimiento`: Para solicitar el restablecimiento
- `procesar_restablecimiento`: Para procesar el restablecimiento con token