String videoLocation(String id) => '/videos/${Uri.encodeComponent(id)}';

String videoAuthorLocation(String userId) =>
    '/videos/author/${Uri.encodeComponent(userId)}';

String? videoDeepLinkLocation(Uri uri) {
  final segments = uri.pathSegments;
  if (segments.length != 2 || segments.last.isEmpty) {
    return null;
  }
  if (uri.hasScheme &&
      uri.scheme != 'https' &&
      !(uri.scheme == 'jast' && uri.host == 'open')) {
    return null;
  }
  return switch (segments.first) {
    'v' => videoLocation(segments.last),
    'u' => videoAuthorLocation(segments.last),
    _ => null,
  };
}
