import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../../core/config.dart';
import '../../../core/errors.dart';
import '../../../core/mock/mock_db.dart';
import '../../../core/network/api_client.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';

/// TODO API: accounts kept on this device. One-time codes are [AppConfig.mockOtp].
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this.db);
  final MockDb db;

  String _hash(String password, String salt) => sha256.convert(utf8.encode('$salt:$password')).toString();

  String _salt() => base64Encode(List.generate(16, (_) => Random.secure().nextInt(256)));

  void _announceCode(String identifier) => debugPrint('[mock] one-time code for $identifier: ${AppConfig.mockOtp}');

  Future<User> _startSession(Map<String, dynamic> account) async {
    final user = User.fromJson(account);
    await db.secure.write(MockDb.sessionKey, user.id);
    await db.secure.write(kAccessTokenKey, 'mock-token-${db.newId('t')}');
    return user;
  }

  void _checkCode(String code) {
    if (code != AppConfig.mockOtp) throw const AppException('invalid_otp', 'That code is not correct.');
  }

  @override
  Future<User?> restore() async {
    final id = await db.secure.read(MockDb.sessionKey);
    if (id == null || await db.secure.read(kAccessTokenKey) == null) return null;
    final account = (await db.accounts()).values.cast<Map<String, dynamic>>().where((a) => a['id'] == id).firstOrNull;
    return account == null ? null : User.fromJson(account);
  }

  @override
  Future<void> register(String identifier, String password) async {
    await db.wait();
    final accounts = await db.accounts();
    if (accounts[identifier]?['verified'] == true) {
      throw const AppException('account_exists', 'An account already exists. Sign in instead.');
    }
    final salt = _salt();
    final isEmail = identifier.contains('@');
    accounts[identifier] = {
      'id': db.newId('usr'),
      'email': isEmail ? identifier : null,
      'phone': isEmail ? null : identifier,
      'created_at': DateTime.now().toIso8601String(),
      'salt': salt,
      'hash': _hash(password, salt),
      'verified': false,
    };
    await db.saveAccounts(accounts);
    _announceCode(identifier);
  }

  @override
  Future<User> verifyOtp(String identifier, String code) async {
    await db.wait();
    _checkCode(code);
    final accounts = await db.accounts();
    final account = accounts[identifier] as Map<String, dynamic>?;
    if (account == null) throw const AppException('not_found', 'Create the account again.');
    account['verified'] = true;
    await db.saveAccounts(accounts);
    return _startSession(account);
  }

  @override
  Future<void> resendOtp(String identifier, OtpPurpose purpose) async {
    await db.wait();
    _announceCode(identifier);
  }

  @override
  Future<User> login(String identifier, String password) async {
    await db.wait();
    final account = (await db.accounts())[identifier] as Map<String, dynamic>?;
    if (account == null || account['hash'] != _hash(password, account['salt'] as String)) {
      throw const AppException('invalid_credentials', 'Wrong email, phone or password.');
    }
    if (account['verified'] != true) {
      _announceCode(identifier);
      throw const AppException('unverified', 'Enter the code we sent to finish creating your account.');
    }
    return _startSession(account);
  }

  @override
  Future<void> requestPasswordReset(String identifier) async {
    await db.wait();
    // The same answer whether or not the account exists.
    _announceCode(identifier);
  }

  @override
  Future<void> resetPassword(String identifier, String code, String newPassword) async {
    await db.wait();
    _checkCode(code);
    final accounts = await db.accounts();
    final account = accounts[identifier] as Map<String, dynamic>?;
    if (account == null) throw const AppException('invalid_otp', 'That code is not correct.');
    final salt = _salt();
    account
      ..['salt'] = salt
      ..['hash'] = _hash(newPassword, salt)
      ..['verified'] = true;
    await db.saveAccounts(accounts);
  }

  @override
  Future<void> logout() async {
    await db.secure.delete(MockDb.sessionKey);
    await db.secure.delete(kAccessTokenKey);
    await db.secure.delete(kRefreshTokenKey);
  }

  @override
  Future<void> deleteAccount() async {
    await db.wait();
    final id = await db.userId();
    final accounts = await db.accounts()
      ..removeWhere((_, a) => (a as Map)['id'] == id);
    await db.saveAccounts(accounts);
    await db.remove(id);
    await logout();
  }
}
