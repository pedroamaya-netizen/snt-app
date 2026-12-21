import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';
import 'package:seniat/features/invoicing/domain/invoicing_access_logic.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_access_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_access_views.dart';

/// Deja pasar a [child] solo si el rol de la persona incluye todos los
/// permisos de [needs]; si no, explica cual falta (como la web: «No tienes
/// permiso para esta pantalla»).
///
/// Es UX, no seguridad: el core valida cada accion. Sin dato del acceso
/// (cargando, con error o un core que no lo publica) deja pasar.
class InvoicingPermissionGate extends ConsumerWidget {
  /// Crea el control.
  const InvoicingPermissionGate({
    required this.needs,
    required this.child,
    this.onBack,
    super.key,
  });

  /// Permisos que pide la pantalla.
  final List<InvoicingPermission> needs;

  /// La pantalla.
  final Widget child;

  /// Volver desde el aviso.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(invoicingAccessProvider).asData?.value;
    final missing = firstMissingPermission(access, needs);
    if (missing == null) return child;
    return InvoicingPermissionDeniedView(permission: missing, onBack: onBack);
  }
}
