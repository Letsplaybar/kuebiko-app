/// Outside the browser there is no WebAuthn yet (#21).
bool supported() => false;

Future<Map> create(Map publicKey) => throw UnsupportedError('passkeys');

Future<Map> get(Map publicKey) => throw UnsupportedError('passkeys');
