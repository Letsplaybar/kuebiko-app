import 'passkey_io.dart' if (dart.library.js_interop) 'passkey_web.dart' as platform;

/// The authenticator of the device (#21): passkeys and security keys through the WebAuthn of the browser. The apps
/// for phones and computers do not offer it yet. Tests put their own in [PasskeyBrowser.instance].
class PasskeyBrowser {
  static PasskeyBrowser instance = PasskeyBrowser();

  /// Whether this device can create and use passkeys here.
  bool get supported => platform.supported();

  /// navigator.credentials.create() with options in the JSON form of WebAuthn; the answer as toJSON() gives it.
  Future<Map> create(Map publicKey) => platform.create(publicKey);

  /// navigator.credentials.get(), the same way.
  Future<Map> get(Map publicKey) => platform.get(publicKey);
}
