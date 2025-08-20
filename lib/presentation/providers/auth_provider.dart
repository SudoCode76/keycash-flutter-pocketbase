import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import '../../data/services/pocketbase_service.dart';

class AuthProvider extends ChangeNotifier {
  final PocketBaseService _pocketBaseService = PocketBaseService();

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _pocketBaseService.isAuthenticated;
  RecordModel? get currentUser => _pocketBaseService.currentUser;

  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _setError(null);

    try {
      await _pocketBaseService.signIn(email, password);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String passwordConfirm,
    required String name,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      await _pocketBaseService.signUp(
        email: email,
        password: password,
        passwordConfirm: passwordConfirm,
        name: name,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void signOut() {
    _pocketBaseService.signOut();
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }
}