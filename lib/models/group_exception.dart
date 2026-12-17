// A group action that failed, with a message that can be shown in a
// SnackBar
class GroupException implements Exception {
  final String message;

  const GroupException(this.message);

  @override
  String toString() => message;
}
