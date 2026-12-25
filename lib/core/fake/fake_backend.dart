import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/matches/model/match_model.dart';
import '../../features/profile/model/profile_model.dart';
import '../constants/app_constants.dart';
import 'fake_seed_data.dart';

/// One saved swipe decision.
class DecisionRecord {
  const DecisionRecord({required this.decision, required this.at});

  final Decision decision;
  final DateTime at;
}

/// Local fake backend. Persists everything in shared_preferences.
class FakeBackend {
  FakeBackend(this._prefs);

  final SharedPreferences _prefs;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Emits when decisions change (used by the matches stream).
  Stream<void> get changes => _changes.stream;

  static const String _accountsKey = 'kindred_accounts_v1';
  static const String _profilesKey = 'kindred_profiles_v1';
  static const String _sessionKey = 'kindred_session_v1';
  static const String _decisionsPrefix = 'kindred_decisions_v1_';

  // ---------------------------------------------------------------- seed

  void seedIfNeeded() {
    if (_prefs.containsKey(_accountsKey)) return;
    final DateTime now = DateTime.now();
    final List<FakeAccount> accounts = FakeSeedData.accounts(now);
    _prefs.setString(
      _accountsKey,
      jsonEncode(accounts.map((FakeAccount a) => a.toJson()).toList()),
    );
    final List<ProfileModel> profiles = FakeSeedData.profiles(now);
    _prefs.setString(
      _profilesKey,
      jsonEncode(<String, dynamic>{
        for (final ProfileModel p in profiles) p.id: p.toJson(),
      }),
    );
    final Map<String, dynamic> decisions = <String, dynamic>{
      for (final MapEntry<String, int> e
          in FakeSeedData.seededDecisionsForArjun.entries)
        e.key: <String, dynamic>{
          'decision': Decision.accept.name,
          'at': now.subtract(Duration(days: e.value)).toIso8601String(),
        },
    };
    _prefs.setString(
      '$_decisionsPrefix${accounts.first.id}',
      jsonEncode(decisions),
    );
  }

  // ------------------------------------------------------------ accounts

  List<FakeAccount> get accounts {
    final String? raw = _prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return <FakeAccount>[];
    final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
    return list
        .map(
          (dynamic e) =>
              FakeAccount.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<void> upsertAccount(FakeAccount account) async {
    final List<FakeAccount> list = accounts;
    final int index = list.indexWhere((FakeAccount a) => a.id == account.id);
    if (index >= 0) {
      list[index] = account;
    } else {
      list.add(account);
    }
    await _prefs.setString(
      _accountsKey,
      jsonEncode(list.map((FakeAccount a) => a.toJson()).toList()),
    );
  }

  FakeAccount? accountByEmail(String email) {
    final String needle = email.trim().toLowerCase();
    for (final FakeAccount a in accounts) {
      if (a.email.toLowerCase() == needle) return a;
    }
    return null;
  }

  FakeAccount? accountById(String id) {
    for (final FakeAccount a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  // ------------------------------------------------------------- session

  String? get sessionUserId => _prefs.getString(_sessionKey);

  Future<void> setSession(String? userId) async {
    if (userId == null) {
      await _prefs.remove(_sessionKey);
    } else {
      await _prefs.setString(_sessionKey, userId);
    }
  }

  // ------------------------------------------------------------ profiles

  Map<String, ProfileModel> get _profiles {
    final String? raw = _prefs.getString(_profilesKey);
    if (raw == null || raw.isEmpty) return <String, ProfileModel>{};
    final Map<String, dynamic> map =
        jsonDecode(raw) as Map<String, dynamic>;
    return map.map(
      (String key, dynamic value) => MapEntry<String, ProfileModel>(
        key,
        ProfileModel.fromJson(Map<String, dynamic>.from(value as Map)),
      ),
    );
  }

  ProfileModel? profileFor(String userId) => _profiles[userId];

  Future<void> saveProfile(ProfileModel profile) async {
    final Map<String, ProfileModel> map = _profiles;
    map[profile.id] = profile;
    await _prefs.setString(
      _profilesKey,
      jsonEncode(<String, dynamic>{
        for (final MapEntry<String, ProfileModel> e in map.entries)
          e.key: e.value.toJson(),
      }),
    );
  }

  // ----------------------------------------------------------- decisions

  Map<String, DecisionRecord> decisionsFor(String userId) {
    final String? raw = _prefs.getString('$_decisionsPrefix$userId');
    if (raw == null || raw.isEmpty) return <String, DecisionRecord>{};
    final Map<String, dynamic> map =
        jsonDecode(raw) as Map<String, dynamic>;
    final Map<String, DecisionRecord> result = <String, DecisionRecord>{};
    map.forEach((String profileId, dynamic value) {
      final Map<String, dynamic> record =
          Map<String, dynamic>.from(value as Map);
      final String name = record['decision'] as String? ?? '';
      final Decision decision = name == Decision.accept.name
          ? Decision.accept
          : Decision.decline;
      result[profileId] = DecisionRecord(
        decision: decision,
        at:
            DateTime.tryParse(record['at'] as String? ?? '') ??
            DateTime.now(),
      );
    });
    return result;
  }

  Future<void> _writeDecisions(
    String userId,
    Map<String, DecisionRecord> map,
  ) async {
    await _prefs.setString(
      '$_decisionsPrefix$userId',
      jsonEncode(<String, dynamic>{
        for (final MapEntry<String, DecisionRecord> e in map.entries)
          e.key: <String, dynamic>{
            'decision': e.value.decision.name,
            'at': e.value.at.toIso8601String(),
          },
      }),
    );
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> saveDecision(
    String userId,
    String profileId,
    Decision decision,
    DateTime at,
  ) async {
    final Map<String, DecisionRecord> map = decisionsFor(userId);
    map[profileId] = DecisionRecord(decision: decision, at: at);
    await _writeDecisions(userId, map);
  }

  /// Removes declined profiles so they show up in Discover again.
  Future<void> clearDeclines(String userId) async {
    final Map<String, DecisionRecord> map = decisionsFor(userId)
      ..removeWhere(
        (String _, DecisionRecord r) => r.decision == Decision.decline,
      );
    await _writeDecisions(userId, map);
  }

  // ------------------------------------------------------------ matching

  List<ProfileModel> candidates() => FakeSeedData.candidates(DateTime.now());

  ProfileModel? candidateById(String id) {
    for (final ProfileModel p in candidates()) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Profiles I accepted that also accepted me, newest first.
  List<MatchModel> matchesFor(String userId) {
    final Map<String, DecisionRecord> decisions = decisionsFor(userId);
    final List<MatchModel> result = <MatchModel>[];
    decisions.forEach((String profileId, DecisionRecord record) {
      if (record.decision != Decision.accept) return;
      if (!FakeSeedData.acceptedMeIds.contains(profileId)) return;
      final ProfileModel? profile = candidateById(profileId);
      if (profile == null) return;
      result.add(MatchModel(profile: profile, matchedAt: record.at));
    });
    result.sort(
      (MatchModel a, MatchModel b) => b.matchedAt.compareTo(a.matchedAt),
    );
    return result;
  }

  void dispose() {
    _changes.close();
  }
}
