import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/age/age_calculator.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/api_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../profile/model/profile_model.dart';
import '../model/match_model.dart';

/// Matches contract. Matches arrive as a stream and update on new decisions.
abstract class MatchRepository {
  Stream<List<MatchModel>> watchMatches(String userId);
}

/// Matches come from GET /matches. A Firestore listener on the matches
/// collection tells the app when a new match appears, then the list reloads.
class FirebaseMatchRepository implements MatchRepository {
  FirebaseMatchRepository({
    FirebaseFirestore? firestore,
    required ApiClient apiClient,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _api = apiClient;

  final FirebaseFirestore _firestore;
  final ApiClient _api;

  @override
  Stream<List<MatchModel>> watchMatches(String userId) {
    late final StreamController<List<MatchModel>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? matchesSub;
    bool refreshing = false;
    bool refreshQueued = false;

    Future<void> refresh() async {
      if (controller.isClosed) return;
      if (refreshing) {
        refreshQueued = true;
        return;
      }
      refreshing = true;
      try {
        final List<dynamic> rows = await _api.get<List<dynamic>>(
          ApiRoutes.matches,
        );
        if (!controller.isClosed) controller.add(_parse(rows));
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      } finally {
        refreshing = false;
        if (refreshQueued && !controller.isClosed) {
          refreshQueued = false;
          await refresh();
        }
      }
    }

    controller = StreamController<List<MatchModel>>(
      onListen: () async {
        await refresh();
        if (controller.isClosed) return;
        try {
          matchesSub = _firestore
              .collection(kMatchesCollection)
              .where('users', arrayContains: userId)
              .snapshots()
              .listen(
                // Every change reloads the list, including the first snapshot.
                // This way a match made during the first load is not missed.
                (QuerySnapshot<Map<String, dynamic>> _) {
                  refresh();
                },
                onError: (Object _) {
                  // The list already has data from GET /matches. Keep it.
                },
              );
        } on FirebaseException {
          // Without the listener, pull-to-refresh and tab reloads still work.
        }
      },
      onCancel: () async {
        await matchesSub?.cancel();
        matchesSub = null;
      },
    );
    return controller.stream;
  }

  List<MatchModel> _parse(List<dynamic> rows) {
    final List<MatchModel> result = <MatchModel>[];
    for (final Object? row in rows) {
      if (row is! Map) continue;
      final Map<String, dynamic> map = Map<String, dynamic>.from(row);
      final String uid = map['uid']?.toString() ?? '';
      if (uid.isEmpty) continue;
      final String firstName = map['firstName']?.toString() ?? '';
      final Object? rawAge = map['age'];
      final int age = rawAge is num ? rawAge.toInt() : 0;
      final DateTime matchedAt =
          DateTime.tryParse(map['matchedAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now();
      final ProfileModel profile = ProfileModel(
        id: uid,
        fullName: firstName,
        gender: '',
        city: map['city']?.toString() ?? '',
        bio: '',
        dateOfBirth: AgeCalculator.dateForAge(age),
        avatarUrl: map['imageUrl']?.toString() ?? '',
      );
      result.add(MatchModel(profile: profile, matchedAt: matchedAt));
    }
    return result;
  }
}
