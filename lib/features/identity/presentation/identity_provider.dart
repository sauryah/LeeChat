import 'package:flutter/foundation.dart';
import 'package:leechat/core/models/user_identity.dart';
import 'package:leechat/features/identity/domain/identity_repository.dart';

class IdentityProvider extends ChangeNotifier {
  final IdentityRepository _identityRepository;

  UserIdentity? _identity;
  bool _isLoading = true;
  String? _errorMessage;

  IdentityProvider({required IdentityRepository identityRepository})
      : _identityRepository = identityRepository {
    initialize();
  }

  UserIdentity? get identity => _identity;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isInitialized => _identity != null;

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _identity = await _identityRepository.createOrLoadIdentity(
        displayName: 'LeeChat User',
      );
    } catch (e) {
      _errorMessage = 'Failed to load identity: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateDisplayName(String newName) async {
    if (_identity == null) return;
    try {
      await _identityRepository.updateDisplayName(newName);
      _identity = _identity?.copyWith(displayName: newName);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to update name: $e';
      notifyListeners();
    }
  }
}
