# Rediseño v3, fase 10: Ayuda, facturación oculta y limpieza

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Los pasos usan casillas (`- [ ]`).

**Goal:** Portar el grupo Ayuda del prototipo, ocultar la facturación tras un interruptor real, retirar
lo que quedó sin uso y dejar el listado de simulados para backend.

**Architecture:** Las pantallas viven en `features/support`, con rutas planas bajo `/help` (públicas,
porque se llega desde el onboarding sin sesión). El certificado vive en `features/portfolio`. Nada de esto
tiene backend.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md` (fase 10, fila «ayuda», anexo C).

## Global Constraints

- Sin dependencias nuevas: `url_launcher` no está en la tabla de CLAUDE.md.
- Español con acentos en la interfaz; comentarios en ASCII; widgets de `core/widgets`.
- Caso de reporte: `SNT-2026-004512`. No portar `NuevaDeclaracion`.
- La pregunta sobre fiscalización se quita: esa función no existe.

## Review Focus

1. Sin sesión: toda la ayuda se abre desde el onboarding y no salta al login.
2. Salir de Reportar o de la cita mientras envía no deja un temporizador vivo.
3. Enlace directo al certificado sin 100 % de cumplimiento no lo muestra.
4. Con `FACTURACION` apagado, `/facturas` no existe.
5. Tipografía grande a 320 px en cada pantalla nueva.

## Tareas

- [ ] **Task 1: Centro de ayuda, Soporte y Términos.** `FaqAccordion`, `HelpCenterScreen`,
  `SupportContactScreen`, `TermsScreen`. Búsqueda sin distinguir acentos.
- [ ] **Task 2: Chat con un asesor.** Extraer `ChatBubble`, `ChatTyping` y `ChatComposer` del asesor.
- [ ] **Task 3: Reportar y Validación asistida.** `ReportKind`, `ReportProblemScreen`,
  `AssistedValidationScreen`. Solo desde Oficinas: la spec prohíbe enlazarla desde el resultado del SAIME.
- [ ] **Task 4: Certificado QR.** `ComplianceCertificateScreen`, `DocumentPdf.qrData`.
- [ ] **Task 5: Rutas.** Cablear los destinos pendientes de Perfil, firmas, identidad y `/privacy`.
- [ ] **Task 6: Facturación oculta.** `AppConfig.invoicingEnabled` (`FACTURACION`).
- [ ] **Task 7: Limpieza.** Borrar los archivos sin referencias, hasta punto fijo.
- [ ] **Task 8: Documentación.** Features, spec, listado final de simulados.
