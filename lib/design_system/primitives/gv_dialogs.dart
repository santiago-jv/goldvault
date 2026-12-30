import 'package:flutter/material.dart';

import '../../theme/gold_theme.dart';

/// Unified confirmation dialog with standard and destructive variants.
Future<bool> showGVConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirmar',
  String cancelLabel = 'Cancelar',
  bool destructive = false,
}) async {
  final c = GVColors.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GVRadius.xl),
        side: BorderSide(color: c.line),
      ),
      title: Text(title, style: GVTxt.h3(c)),
      content: Text(message, style: GVTxt.sm(c, color: c.mut)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx, false),
          child: Text(cancelLabel, style: GVTxt.sm(c, color: c.mut)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx, true),
          child: Text(
            confirmLabel,
            style: GVTxt.sm(c, weight: FontWeight.w700, color: destructive ? c.red : c.txt),
          ),
        ),
      ],
    ),
  );
  return result == true;
}

/// Unified form dialog chrome for lightweight inline creation flows.
Future<T?> showGVFormDialog<T>({required BuildContext context, required WidgetBuilder builder}) {
  return showDialog<T>(context: context, builder: builder);
}

/// Standardized dialog shell matching GoldVault surface geometry.
class GVDialogFrame extends StatelessWidget {
  final String title;
  final Widget content;
  final List<Widget> actions;

  const GVDialogFrame({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return AlertDialog(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GVRadius.xl),
        side: BorderSide(color: c.line),
      ),
      title: Text(title, style: GVTxt.h3(c)),
      content: content,
      actions: actions,
    );
  }
}
