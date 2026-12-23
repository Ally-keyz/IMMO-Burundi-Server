/// Where to send a user after they authenticate.
///
/// Sending an enquiry or a rental application needs a session, so those routes
/// bounce a signed-out visitor to sign-in and pass the original location along.
/// Without this the applicant would land back on Home with a half-filled form
/// gone and no idea which flat they were looking at.
///
/// The value arrives from a query string, so it is treated as untrusted: only an
/// in-app absolute path is honoured. `//evil.example` is protocol-relative and
/// would leave the app entirely; `https://evil.example` is an absolute URL.
/// Both must fall back to Home instead of being navigated to.
String? authReturnPath(String? raw) {
  if (raw == null) return null;
  final String path = raw.trim();
  if (path.isEmpty) return null;
  if (!path.startsWith('/')) return null;
  if (path.startsWith('//')) return null;
  if (path.contains('\\')) return null;
  return path;
}
