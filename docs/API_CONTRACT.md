# SafeDiary Clinical: contrato con safediary-platform

La app usa los endpoints actuales, con `Authorization: Bearer <token>`. No usa
`X-Account-Id`, `X-Role`, acceso directo a PostgreSQL ni identidades simuladas.
El ID de cuenta IAM y el ID de ficha de Clinician Directory son distintos.

| Pantalla / acción | Endpoint |
| --- | --- |
| Acceso profesional | `POST /api/v1/authentication/sign-in` |
| Registro profesional | `POST /api/v1/authentication/sign-up`, rol `PSYCHOLOGIST` |
| Ficha propia | `GET /api/v1/clinicians/me` |
| Crear / editar ficha y tarifa | `POST /api/v1/clinicians`, `PUT /api/v1/clinicians/{id}` |
| Publicar / ocultar | `POST / DELETE /api/v1/clinicians/{id}/publication` |
| Estado de verificación | `GET /api/v1/clinicians/{id}/verification` |
| Solicitar revisión | `POST /api/v1/clinicians/{id}/verification-requests` |
| Solicitudes y pacientes | `GET /api/v1/contact-requests` |
| Aceptar / rechazar contacto | `PATCH /api/v1/contact-requests/{id}/decision` |
| Chat | `GET / POST /api/v1/contact-requests/{id}/messages` |
| Agenda | `GET /api/v1/schedule/agenda?from=...&to=...` |
| Horarios de un día | `GET /api/v1/schedule/clinicians/{id}/slots?date=yyyy-MM-dd` |
| Reemplazar disponibilidad semanal | `PUT /api/v1/schedule/availability`, cuerpo array |
| Proponer horario | `POST /api/v1/schedule/proposals` |
| Cancelar cita | `POST /api/v1/appointments/{id}/cancellation` |
| Estado de la atención | `GET /api/v1/appointments/{id}/session` |
| Entrar a videollamada | `POST /api/v1/appointments/{id}/session/access` |
| Cerrar atención | `POST /api/v1/appointments/{id}/session/closure` |
| Contexto con consentimiento | `GET /api/v1/appointments/{id}/authorized-summary` |
| Estado Stripe Connect | `GET /api/v1/payments/connect/accounts/{accountId}` |
| Configurar cobros | `POST /api/v1/payments/connect/accounts` |

Los instantes se envían en UTC; el calendario y las horas visibles usan Lima
(UTC-5). La agenda consulta un intervalo de 61 días que contiene la selección,
por debajo del máximo de 62 días del backend.

El chat consulta novedades cada 8 segundos solo mientras está visible y la app
está activa. La agenda se actualiza cada 15 segundos. Los errores de red no se
presentan como listas vacías exitosas. Los mensajes en borrador se mantienen
si el envío falla. Las respuestas de una sesión anterior se descartan.

## Límites del backend reflejados en la interfaz

- No hay consulta de nombres de pacientes para profesionales. Se utiliza
  `Paciente #<patientAccountId>`; no se consultan perfiles privados ajenos.
- No hay endpoint para leer la configuración semanal de disponibilidad. La
  edición crea una configuración completa nueva y pide confirmar el reemplazo.
- Solo existe una tarifa vigente por ficha, con duración y moneda. No se inventan
  paquetes de tres tarifas como los del mockup exploratorio.
- No hay endpoints de saldo, historial de ingresos ni solicitudes de retiro del
  profesional. La pantalla muestra únicamente el resumen de importes de citas
  visibles de la agenda (`CONFIRMED` y `HELD`), sin inventar balances ni
  retiros. El onboarding de Stripe Connect se ejecuta dentro de un WebView
  embebido que intercepta `/api/v1/payments/connect/return` y
  `/api/v1/payments/connect/refresh` y refresca el estado al finalizar; requiere
  que las credenciales correspondientes estén configuradas en el backend.
- Las credenciales se envían como referencia `private://`; el backend no ofrece
  subida de documentos. La aprobación solo corresponde al personal autorizado.
- La videollamada abre la URL del proveedor en el navegador después de validar
  la ventana de acceso en el servidor. No se simula una videollamada en Flutter.
- El resumen se consulta a demanda, no se guarda en disco, se elimina al pasar a
  segundo plano y se vuelve a validar al regresar. No equivale a acceso al diario.
- La app no invoca el simulador de pagos ni aprueba reservas por el paciente.

## Referencias de diseño

`SafeDiary_Doc/docs/30-chap-3.md`, guías 3.1.1 y arquitectura 3.1.2. Mockups
`mu-m27`, `mu-m28`, `mu-m29`, `mu-m30`, `mu-m31` y perfiles en `profiles-bc`.
Se usa Agenda / Pacientes / Pagos, texto en español, logo original, Roboto Flex,
fondo `#F9F9FF`, azul `#01284B` y verde `#006B5F`. Se omiten afirmaciones de
cifrado E2E, nombres privados, diagnósticos, saldos y estadísticas no respaldadas
por el backend.
