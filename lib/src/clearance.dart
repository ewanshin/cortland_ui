import 'package:flutter/widgets.dart';

/// A host of messages that keeps them above the bars and panels at the bottom of the window.
///
/// Not exported: [CortlandMessagesClearance] reports to it.
mixin CortlandClearanceHost<T extends StatefulWidget> on State<T> {
  final _clearances = <Object, ({double height, bool aboveKeyboard})>{};

  /// Whether a message is up, so that a change of room needs a rebuild.
  bool get showsMessage;

  /// The tallest bar at the bottom of the window, which the keyboard covers.
  double get barClearance => _tallest(aboveKeyboard: false);

  /// The tallest panel at the bottom of the window, which rides on the keyboard.
  double get sheetClearance => _tallest(aboveKeyboard: true);

  double _tallest({required bool aboveKeyboard}) {
    var height = 0.0;
    for (final c in _clearances.values) {
      if (c.aboveKeyboard == aboveKeyboard && c.height > height) height = c.height;
    }
    return height;
  }

  void reserveClearance(Object owner, double height, {required bool aboveKeyboard}) {
    final value = (height: height, aboveKeyboard: aboveKeyboard);
    if (_clearances[owner] == value) return;
    _clearances[owner] = value;
    if (showsMessage && mounted) setState(() {});
  }

  void releaseClearance(Object owner) {
    if (_clearances.remove(owner) != null && showsMessage && mounted) setState(() {});
  }
}
