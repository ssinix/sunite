// Returns the error message, or null if the e-mail is fine
String? validateSuEmail(String email) {
  if (!email.endsWith('@sabanciuniv.edu')) {
    return "Must be @sabanciuniv.edu";
  }
  if (!RegExp(r'^[^\s@]+@sabanciuniv\.edu$').hasMatch(email)) {
    return "This e-mail address is not valid.";
  }
  return null;
}
