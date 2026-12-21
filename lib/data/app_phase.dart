
enum AppPhase {
  /// Reading what is stored on this device.
  starting,

  /// The server of the web app has to be set up first.
  setup,

  /// No client is chosen. In the web app that means: log in.
  signedOut,
  ready,
}
