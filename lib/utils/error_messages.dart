import 'package:firebase_core/firebase_core.dart';

// Turns a Firebase error into a short message for a SnackBar or an
// error state, instead of showing the raw exception text.
String friendlyErrorMessage(Object error) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You don\'t have permission to do that.';
      case 'unavailable':
        return 'Can\'t reach the server. Check your connection and try again.';
      case 'not-found':
        return 'This item no longer exists.';
    }
    if (error.message != null && error.message!.isNotEmpty) {
      return error.message!;
    }
  }
  return 'Something went wrong. Please try again.';
}
