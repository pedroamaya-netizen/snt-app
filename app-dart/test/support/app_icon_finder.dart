import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// El equivalente de `find.byIcon` para los iconos de la app, que no son
/// `Icon` sino `AppIcon`.
Finder findAppIcon(AppIconData icon) => find.byWidgetPredicate(
  (widget) => widget is AppIcon && widget.icon == icon,
  description: 'AppIcon(${icon.name})',
);
