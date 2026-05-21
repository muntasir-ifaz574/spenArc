import 'package:flutter/material.dart';

class SessionService extends ChangeNotifier {
  bool _isAuthenticated;
  String? _redirectPath;

  SessionService({bool isAuthenticated = false}) : _isAuthenticated = isAuthenticated;

  bool get isAuthenticated => _isAuthenticated;
  String? get redirectPath => _redirectPath;

  void setAuthenticated(bool value) {
    if (_isAuthenticated != value) {
      _isAuthenticated = value;
      notifyListeners();
    }
  }

  void setRedirectPath(String? path) {
    _redirectPath = path;
  }

  Future<bool> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 1500));
    _isAuthenticated = true;
    notifyListeners();
    return true;
  }

  void logout() {
    _isAuthenticated = false;
    _redirectPath = null;
    notifyListeners();
  }
}
