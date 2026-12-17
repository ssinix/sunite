import 'package:cloud_firestore/cloud_firestore.dart';

// Safe reads from a Firestore document's data. A field can be missing,
// null or of the wrong type (e.g. after an edit by hand in the console),
// so each function returns a default instead of throwing like an `as`
// cast would.

String readString(Object? value) => value is String ? value : '';

int readInt(Object? value) => value is num ? value.toInt() : 0;

List<String> readStringList(Object? value) {
  if (value is! List) return <String>[];
  return value.whereType<String>().toList();
}

DateTime? readDate(Object? value) => value is Timestamp ? value.toDate() : null;
