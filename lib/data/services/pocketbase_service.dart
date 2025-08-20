import 'package:pocketbase/pocketbase.dart';
import '../../core/constants/api_constants.dart';

class PocketBaseService {
  static final PocketBaseService _instance = PocketBaseService._internal();
  factory PocketBaseService() => _instance;
  PocketBaseService._internal();

  late final PocketBase _pb;

  PocketBase get pb => _pb;

  void initialize() {
    _pb = PocketBase(ApiConstants.baseUrl);
  }

  // Authentication methods
  Future<RecordAuth> signIn(String email, String password) async {
    try {
      return await _pb.collection('users').authWithPassword(email, password);
    } catch (e) {
      throw Exception('Error signing in: $e');
    }
  }

  Future<RecordModel> signUp({
    required String email,
    required String password,
    required String passwordConfirm,
    required String name,
  }) async {
    try {
      final body = <String, dynamic>{
        "email": email,
        "password": password,
        "passwordConfirm": passwordConfirm,
        "name": name,
      };

      return await _pb.collection('users').create(body: body);
    } catch (e) {
      throw Exception('Error signing up: $e');
    }
  }

  void signOut() {
    _pb.authStore.clear();
  }

  bool get isAuthenticated => _pb.authStore.isValid;

  RecordModel? get currentUser => _pb.authStore.model;
}