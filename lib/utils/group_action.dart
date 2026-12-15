import 'package:flutter/material.dart';
import 'package:sunite/models/group_exception.dart';
import 'package:sunite/utils/snackbar_utils.dart';

// Waits for a GroupProvider action, then shows [done] in a SnackBar, or
// the error's message if it failed. Returns whether the action worked.
Future<bool> runGroupAction(
  BuildContext context,
  Future<void> Function() action, {
  required String done,
}) async {
  try {
    await action();
    if (context.mounted) showAppSnackBar(context, done);
    return true;
  } on GroupException catch (error) {
    if (context.mounted) showAppSnackBar(context, error.message);
    return false;
  }
}
