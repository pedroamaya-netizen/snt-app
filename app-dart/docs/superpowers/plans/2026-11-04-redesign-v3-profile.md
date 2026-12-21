# Rediseño v3, fase 7 (Perfil y datos): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que Perfil, Seguridad, Biometría, Apariencia, Preferencias, Editar perfil, Domicilios, Empresas y Verificar identidad sigan el prototipo v3 sin perder las integraciones reales.

**Architecture:** cada pantalla se rehace en su lugar con el kit v3. Lo que no tiene backend vive en memoria durante la sesión y va al listado. Las invitaciones viven en un solo almacén de `core/profile` (anexo B, inconsistencia 3).

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3, go_router 17, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`: fase 7, fila perfil-datos, «Simulados», anexo B (inconsistencias 1, 3 y 6).

**Referencia visual:** `../SeniatApp-03-11/src/app/v3/grupos/perfil-datos.tsx` (128-446, 592-835) y `grupos/ayuda.tsx` (283-352).

**Forma de ejecución:** Ezequiel pidió seguir sin parar hasta terminar las fases 7, 8 y 10 (2026-11-04), y revisar todo junto con flujos de prueba al final.

## Decisiones

| # | Tema | Decisión |
|---|---|---|
| 1 | Biometría | Real: activar pide la huella y guarda el acceso con `BiometricSessionStore`; desactivar lo borra |
| 2 | 2FA y sesiones activas | Simulados, en memoria. «Cerrar» quita la sesión de la lista |
| 3 | Tema | Solo existe el tema claro: las otras dos opciones van apagadas, «Disponible próximamente». Un tema que no cambia nada mentiría |
| 4 | Editar perfil | Correo y teléfono reales, sin código, como Actualizar RIF. Foto local, solo en memoria |
| 5 | Cambiar clave | Sigue el flujo real por código, con la cuenta de la sesión |
| 6 | Domicilios | `domicilios` reemplaza a la ficha. «Actualizar domicilio fiscal» abre Actualizar RIF con el domicilio marcado. Se borran las rutas de edición del domicilio, que quedan sin llegada |
| 7 | Otras direcciones | Simuladas, en memoria, con los catálogos reales de `FiscalAddressFields` |
| 8 | Mis empresas | Las reales de la sesión. La invitación es simulada, en un solo almacén con el selector de perfiles. Una aceptada no ofrece «Ir a la empresa»: no existe en el backend |
| 9 | Verificar identidad | Cinco pasos simulados con cámara real. La foto no se envía y no cambia «Identidad verificada» |
| 10 | Perfil de empresa | Usa los datos de la sesión, oculta Mis empresas y suma «Usuarios autorizados» |

## Global Constraints

- Trato de usted, títulos de 6 palabras como máximo, sin partir RIF, cédulas ni montos.
- `features/*` no se importan entre sí; las pantallas reciben callbacks y el router compone.
- Ninguna llamada real se pierde: `profile/me`, `addresses/me`, `PUT email/phones/addresses`, recuperación de clave, reingreso biométrico.
- Riverpod 3: reintento desactivado en los providers con I/O. No correr `pub upgrade`. Usar `fvm`.
- Cada pantalla se monta en los tests a 320 px con tipografía al 160 %.

## Review Focus

1. Biometría sin sensor o cancelada: no queda como activa ni guarda el acceso.
2. Cerrar sesión: las direcciones, las invitaciones y la foto en memoria se limpian.
3. Actualizar el domicilio desde Domicilios: llega al paso 2 con el domicilio marcado y al volver no pierde nada.
4. Editar correo o teléfono: un rechazo del padrón se muestra y no se presenta como guardado.
5. Empresa con la identidad caída: Perfil muestra el error con un reintento que sirve.

---

### Task 1: Perfil
**Files:** `lib/features/profile/presentation/screens/profile_screen.dart`, `lib/core/router/app_router.dart`, `test/features/profile/presentation/profile_screens_test.dart`.
**Produces:** `ProfileScreen({required actions, onDestination, onEdit, onLogout})`; `ProfileDestination` suma `identity`, `appearance`, `support`, `terms`, `authorizedUsers`.
- [ ] Tests: tarjeta con nombre, RIF, etiqueta y completitud; grupos del prototipo; empresa sin Mis empresas y con Usuarios autorizados; error con reintento que pide la identidad; 320 px al 160 %.
- [ ] Verlos fallar, implementar sobre `AppTabScaffold`, verlos pasar. Commit.

### Task 2: Seguridad, Biometría y Apariencia
**Files:** `security_screen.dart`, `biometric_access_screen.dart` (nuevo), `appearance_screen.dart`, `profile_notifier.dart`, `profile_routes.dart`.
**Produces:** `biometricAccessProvider` con `enable()` y `disable()`; `SecurityScreen({onBack, onChangePassword, onActivateBiometrics})`.
- [ ] Tests: activar guarda el acceso; cancelar o sin sensor no lo guarda; desactivar lo borra; «Cerrar» quita la sesión; temas apagados.
- [ ] Verlos fallar, implementar, verlos pasar. Commit.

### Task 3: Preferencias y Editar perfil
**Files:** `notification_preferences_screen.dart`, `edit_profile_screen.dart` (nuevo), `edit_contact_screen.dart` (nuevo), `profile_routes.dart`.
**Produces:** `profilePhotoProvider`; rutas `/perfil/editar`, `/perfil/editar/correo`, `/perfil/editar/telefono`.
- [ ] Tests: prueba de notificación; foto en memoria; correo guardado con aviso; rechazo mostrado; mismo dato no escribe.
- [ ] Verlos fallar, implementar, verlos pasar. Commit.

### Task 4: Domicilios
**Files:** `fiscal_address_screen.dart`, `other_address_form_screen.dart` (nuevo), `rif_update_screen.dart`, `profile_routes.dart`.
**Produces:** `otherAddressesProvider`; `RifUpdateScreen(startWithAddress: bool)`; `ProfileRoutes.rifUpdateAddress`.
- [ ] Tests: lista, hoja de aviso, Actualizar RIF con domicilio marcado, agregar, duplicada, editar, eliminar, limpieza al cerrar sesión.
- [ ] Verlos fallar, implementar, borrar las rutas viejas, verlos pasar. Commit.

### Task 5: Empresas
**Files:** `linked_companies_screen.dart`, `lib/core/profile/company_invitations.dart` (nuevo), `profile_selector_screen.dart`.
**Produces:** `companyInvitationsProvider` con `accept()` y `reject()`.
- [ ] Tests: segmento, detalle, aceptar, rechazar, cancelar, selector con el mismo almacén, limpieza al cerrar sesión.
- [ ] Verlos fallar, implementar, verlos pasar. Commit.

### Task 6: Verificar identidad
**Files:** `identity_verification_screen.dart` (nuevo), `profile_routes.dart`.
**Produces:** `ProfileRoutes.identity`.
- [ ] Tests: cédula inválida, documento, frente y reverso, pasaporte de una cara, lectura, revisión, resultado.
- [ ] Verlos fallar, implementar, verlos pasar. Commit.

### Task 7: Cierre de la fase 7
**Files:** docs de `profile`, `notifications`, `design-system`, listado de backend y spec.
- [ ] `make ci` en verde. Commit.
