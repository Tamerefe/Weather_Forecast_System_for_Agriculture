import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../theme.dart';

/// Asks before deleting something. [message] is already translated.
Future<bool> confirmDelete(BuildContext context, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: ctx.farm.bad),
            child: Text(ctx.tr('Delete')),
          ),
        ],
      ),
    ) ??
    false;
