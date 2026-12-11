// Field the error is shown under (none = SnackBar)
enum AuthField { email, password, none }

class AuthFailure implements Exception {
  final String message;
  final AuthField field;

  const AuthFailure(this.message, {this.field = AuthField.none});

  @override
  String toString() => message;
}
