import '../model/match_model.dart';

/// Matches contract. Matches arrive as a stream and update on new decisions.
abstract class MatchRepository {
  Stream<List<MatchModel>> watchMatches(String userId);
}
