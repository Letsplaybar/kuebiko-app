
/// The address of an author of a library; books without an author are `~`. [elsewhere]: the works not on the
/// server (#67).
String authorPath(int library, String key, {bool elsewhere = false}) =>
    '/library/$library/authors/${Uri.encodeComponent(key.isEmpty ? '~' : key)}${elsewhere ? '?tab=elsewhere' : ''}';
