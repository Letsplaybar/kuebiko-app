
/// A conversion that ended without a file; [reason] is the message of the server.
class ConversionFailed implements Exception {
  ConversionFailed(this.reason);

  final String? reason;

  @override
  String toString() => reason ?? 'ConversionFailed';
}
