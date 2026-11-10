# Bounded contexts de la aplicación profesional

La aplicación se organiza por sus tres destinos principales. Sigue el patrón
del proyecto Android: modelos y contratos en `domain`, adaptadores REST en
`infrastructure`, pantallas en `presentation/views` y estado en
`presentation/viewmodels`. La separación es del cliente Flutter; continúa
utilizando el monolito y los mismos contratos de `safediary-platform`.

| Contexto | Estado y modelos propios | Repositorio |
| --- | --- | --- |
| `agenda` | Fecha seleccionada, citas, disponibilidad diaria, sesiones, contexto autorizado | `AgendaRepository` / `RestAgendaRepository` |
| `patients` | Contactos, solicitudes, mensajes de coordinación | `PatientsRepository` / `RestPatientsRepository` |
| `payments` | Estado de la cuenta conectada y enlace de configuración de cobros | `PaymentsRepository` / `RestPaymentsRepository` |

Cada repositorio REST implementa el contrato de su contexto y recibe el cliente
HTTP autenticado compartido. Los dominios no importan Flutter, adaptadores REST
ni dominios de otros contextos. Los adaptadores no llaman a otros contextos.

## Composición y elementos compartidos

`app/clinical_controller.dart` crea los tres modelos de vista y comparte con
ellos una generación de sesión (`AccountScope`). Mantiene únicamente la sesión,
el perfil profesional y su carga. La agenda, los pacientes y el estado de cobros
pertenecen a sus respectivos modelos de vista.

`shared` contiene identidad, perfil y verificación profesionales, tema, widgets,
hora de Lima, almacenamiento seguro y cliente HTTP. El repositorio
`ProfessionalAccessRepository` se limita a autenticación, ficha y verificación:
no contiene endpoints de citas, conversaciones ni cobros. No se crean destinos
de navegación adicionales para esos elementos compartidos.

## Comunicación entre pantallas

La composición de la aplicación se entrega a las vistas para navegar y coordinar
acciones que afectan varios destinos. La vista de pacientes consulta las citas
del modelo de Agenda por `contactRequestId`; el chat puede abrir el detalle de
una cita o una propuesta. La propuesta recibe el contacto seleccionado. Esta
integración ocurre en presentación; los repositorios y dominios permanecen
separados. La edición de tarifa utiliza el perfil compartido porque la tarifa
es propiedad de la ficha en el contrato actual del backend.

## Sesión, concurrencia y errores

Cada módulo tiene su propio estado de carga y error. Un fallo al consultar la
agenda permite actualizar pacientes y cobros. Las vistas muestran el error del
módulo correspondiente. La respuesta anterior de una selección de fecha se
descarta si el usuario ya eligió otra fecha.

Al cerrar sesión se invalida primero la generación y se limpian los tres
contextos. Ninguna respuesta pendiente puede repoblar datos de la cuenta
anterior. El cliente HTTP sigue descartando respuestas tardías por token y
cierra la sesión ante un 401 vigente. Los mensajes y resúmenes siguen sin
persistirse en disco.

## Comprobaciones

`test/bounded_contexts_test.dart` verifica dependencias entre capas, aislamiento
de fallos, descarte de respuestas al cerrar sesión y cambios rápidos de fecha.
Las pruebas existentes siguen cubriendo autenticación, contratos REST y UI,
incluido el teclado del chat. La prueba de integración recorre los tres destinos
contra el backend local sin enviar mensajes ni realizar operaciones de cobro.
