# Auditoría de recorridos contra la demo

Comparación realizada contra la navegación efectiva de
`App SENIAT DEMO v 1.0.0/src/app/App.tsx`. Los documentos importados de Figma se usaron como contexto,
pero el orden de los `case` y sus callbacks fue la fuente para saber qué pantalla sigue realmente.

## Resultado

| Recorrido | Orden verificado en Flutter | Resultado |
|---|---|---|
| Persona natural · usuario existente | selección → login → consulta de cuenta → introducción → identidad → SAIME → correo → teléfono → cédula → foto facial → domicilio → resumen → contraseña → biometría → confirmación → Home personal | Alineado. Se agregó la consulta de cuenta que faltaba y se corrigió el destino final |
| Persona natural · usuario nuevo | selección → cédula → SAIME → correo → teléfono → cédula adjunta → foto facial → domicilio → resumen → credenciales → biometría → confirmación → Home personal | Alineado. Flutter separa entrada, OTP y resultado en rutas explícitas sin alterar el orden semántico |
| Persona jurídica · empresa existente | selección → login empresarial → panel limitado → persona autorizada → cédula → prueba de vida → identidad confirmada → Home empresarial | Alineado; conserva el perfil jurídico al entrar al Home |
| Persona jurídica · empresa nueva con RIF | selección → RIF (SAREN, hoy demo) → panel → cédula → login personal → onboarding de persona natural si está pendiente → Home personal | **Diverge a propósito** desde el 2026-10-22: la demo activa la empresa y termina en el Home empresarial; la app recorre lo mismo que el camino A y no inscribe la empresa hasta que se defina cómo. Ver [onboarding.md](onboarding.md#camino-b-igual-que-el-a-sin-empresa-a-la-que-cambiarse) |

## Diferencias deliberadas que no cambian el recorrido

- Flutter divide OTP, capturas y resultados en rutas individuales para conservar el botón Atrás y
  permitir pruebas aisladas. La demo agrupa algunas de esas fases dentro de un mismo componente.
- Los contadores de onboarding se derivan de los enums del dominio; no se copiaron los totales
  inconsistentes escritos a mano en distintas versiones del prototipo.
- Los cuatro cierres crean una sesión demo y seleccionan explícitamente el perfil antes de abrir
  `/home`. El guard sigue decidiendo si primero corresponde configurar notificaciones.

## Home

Se compararon las dos funciones renderizadas por la demo (`HomeScreen` y `HomeEmpresa`) contra
`PersonalHomeView` y `CompanyHomeView`. El orden, los bloques visibles y los datos de demostración
quedaron reflejados en Flutter. Los destinos que pertenecen a módulos futuros siguen fuera de este
inventario: esta auditoría no reactivó declaraciones, pagos, facturación, fiscalizaciones ni otras
funciones podadas de la versión móvil 1.0.0.
