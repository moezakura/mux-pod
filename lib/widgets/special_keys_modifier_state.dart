import 'package:flutter/foundation.dart';

class SpecialKeysModifierState extends ChangeNotifier {
  bool _shiftPressed = false;
  bool _ctrlLatched = false;
  bool _ctrlLocked = false;
  bool _altPressed = false;

  bool get shift => _shiftPressed;
  bool get ctrl => _ctrlLatched || _ctrlLocked;
  bool get ctrlLatched => _ctrlLatched;
  bool get ctrlLocked => _ctrlLocked;
  bool get alt => _altPressed;

  bool get any => _shiftPressed || ctrl || _altPressed;

  void toggleShift() {
    _shiftPressed = !_shiftPressed;
    notifyListeners();
  }

  void toggleCtrl() {
    if (_ctrlLocked) {
      _ctrlLocked = false;
      _ctrlLatched = false;
    } else if (_ctrlLatched) {
      _ctrlLatched = false;
      _ctrlLocked = true;
    } else {
      _ctrlLatched = true;
    }
    notifyListeners();
  }

  void toggleAlt() {
    _altPressed = !_altPressed;
    notifyListeners();
  }

  List<String> consumeAll() {
    final consumed = <String>[];
    var changed = false;
    if (_shiftPressed) {
      _shiftPressed = false;
      consumed.add('S');
      changed = true;
    }
    if (_ctrlLatched) {
      _ctrlLatched = false;
      consumed.add('C');
      changed = true;
    } else if (_ctrlLocked) {
      consumed.add('C');
    }
    if (_altPressed) {
      _altPressed = false;
      consumed.add('M');
      changed = true;
    }
    if (changed) notifyListeners();
    return consumed;
  }

  void clearAll() {
    if (!any) return;
    _shiftPressed = false;
    _ctrlLatched = false;
    _ctrlLocked = false;
    _altPressed = false;
    notifyListeners();
  }

  bool consumeCtrl() {
    if (!_ctrlLatched && !_ctrlLocked) return false;
    if (_ctrlLatched) {
      _ctrlLatched = false;
      notifyListeners();
    }
    return true;
  }

  bool consumeAlt() {
    if (!_altPressed) return false;
    _altPressed = false;
    notifyListeners();
    return true;
  }
}
