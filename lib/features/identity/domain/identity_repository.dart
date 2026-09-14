import 'package:leechat/core/crypto/identity_keypair.dart';
import 'package:leechat/core/models/user_identity.dart';

abstract class IdentityRepository {
  Future<UserIdentity?> getIdentity();
  Future<IdentityKeyPair?> getKeyPair();
  Future<UserIdentity> createOrLoadIdentity({String displayName = 'Anonymous'});
  Future<void> updateDisplayName(String displayName);
  Future<bool> hasIdentity();
}
