part of 'app_state.dart';

/// Pinned libraries and the design.
extension AppStatePins on AppState {
  Future<void> _loadPins() async {
    final stored = await storage.read(key: _pinKey);
    final ids = stored == null ? null : (jsonDecode(stored) as List).whereType<int>().toList();
    _pinned = ids ?? libraries.take(5).map((l) => l.id).toList();
  }

  void _pinsChanged() {
    pinsChangedEvent.broadcast();
    storage.write(key: _pinKey, value: jsonEncode(_pinned));
  }

  void togglePin(Library library) {
    if (!_pinned.remove(library.id)) _pinned.add(library.id);
    _pinsChanged();
  }

  /// Moves a library in the side menu to [index] of the list without it.
  void movePinned(Library library, int index) {
    _pinned.remove(library.id);
    _pinned.insert(index.clamp(0, _pinned.length), library.id);
    _pinsChanged();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    themeModeChangedEvent.broadcast(Value(mode));
    storage.write(key: AppState._themeKey, value: mode.name);
  }

  // ----------------------------------------------------------------------------- books: read, get
}
