import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// The JSON helpers of WebAuthn turn the options of the server into what the browser takes and its answer back into
/// JSON (Chrome 129, Safari 18, Firefox 119 and later).
JSObject? _credential() {
  final type = globalContext['PublicKeyCredential'];
  return type is JSObject && type.has('parseCreationOptionsFromJSON') ? type : null;
}

bool supported() => _credential() != null;

Future<Map> create(Map publicKey) async {
  final options = _credential()!.callMethod<JSObject>('parseCreationOptionsFromJSON'.toJS, publicKey.jsify());
  final created = await web.window.navigator.credentials
      .create(web.CredentialCreationOptions(publicKey: options as web.PublicKeyCredentialCreationOptions))
      .toDart;
  return (created! as JSObject).callMethod<JSObject>('toJSON'.toJS).dartify()! as Map;
}

Future<Map> get(Map publicKey) async {
  final options = _credential()!.callMethod<JSObject>('parseRequestOptionsFromJSON'.toJS, publicKey.jsify());
  final used = await web.window.navigator.credentials
      .get(web.CredentialRequestOptions(publicKey: options as web.PublicKeyCredentialRequestOptions))
      .toDart;
  return (used! as JSObject).callMethod<JSObject>('toJSON'.toJS).dartify()! as Map;
}
