import '../../data/models/freezed/entity_models.dart';
import '../../data/repositories/web_data_store.dart';

/// Resolves internal team IDs (e.g. `team_141`) to real, human-readable
/// (and optionally localized) club names, ensuring internal IDs never leak to UI.
class TeamNameResolver {
  TeamNameResolver._();

  static final RegExp _rawTeamIdPattern = RegExp(
    r'^team_[a-zA-Z0-9_-]+$',
    caseSensitive: false,
  );

  static const Map<String, String> _knownTeamNames = {
    'team_418': 'Real Madrid',
    'team_131': 'FC Barcelona',
    'team_985': 'Manchester United',
    'team_5': 'AC Milan',
    'team_46': 'Inter Milan',
    'team_506': 'Juventus',
    'team_27': 'Bayern Munich',
    'team_11': 'Arsenal',
    'team_631': 'Chelsea',
    'team_31': 'Liverpool',
    'team_583': 'Paris Saint-Germain',
    'team_281': 'Manchester City',
    'team_13': 'Atlético Madrid',
    'team_16': 'Borussia Dortmund',
    'team_148': 'Tottenham Hotspur',
    'team_141': 'Galatasaray',
    'team_36': 'Fenerbahçe',
    'team_114': 'Beşiktaş',
    'team_610': 'Ajax',
    'team_294': 'SL Benfica',
    'team_720': 'FC Porto',
    'team_336': 'Sporting CP',
    'team_12': 'AS Roma',
    'team_6195': 'SSC Napoli',
    'team_162': 'AS Monaco',
    'team_1041': 'Olympique Lyon',
    'team_244': 'Olympique Marseille',
    'team_15': 'Bayer Leverkusen',
    'team_368': 'Sevilla FC',
    'team_1049': 'Valencia CF',
  };

  static const Map<String, Map<String, String>> _localizedTeamNames = {
    'tr': {
      'team_27': 'Bayern Münih',
    },
    'de': {
      'team_27': 'FC Bayern München',
    },
  };

  static const Map<String, String> _unknownClubFallback = {
    'tr': 'Kulüp',
    'en': 'Club',
    'de': 'Verein',
    'es': 'Club',
    'fr': 'Club',
    'it': 'Club',
  };

  static bool isRawTeamId(String value) =>
      _rawTeamIdPattern.hasMatch(value.trim());

  /// Resolves a single [teamIdOrName] to its real display name.
  /// Never returns a raw `team_XXX` identifier.
  static String resolveTeamName(
    String teamIdOrName, {
    String lang = 'en',
    Iterable<Team>? teams,
  }) {
    final trimmed = teamIdOrName.trim();
    if (trimmed.isEmpty) {
      return _unknownClubFallback[lang.toLowerCase()] ?? 'Club';
    }

    final normalizedLang = lang.toLowerCase();
    final localized = _localizedTeamNames[normalizedLang]?[trimmed];
    if (localized != null && localized.isNotEmpty) {
      return localized;
    }

    final sourceTeams = teams ?? WebDataStore.instance.teams;
    for (final team in sourceTeams) {
      if (team.id == trimmed &&
          team.name.trim().isNotEmpty &&
          !isRawTeamId(team.name)) {
        return team.name.trim();
      }
    }

    final known = _knownTeamNames[trimmed];
    if (known != null) return known;

    if (!isRawTeamId(trimmed)) {
      return trimmed;
    }

    return _unknownClubFallback[normalizedLang] ?? 'Club';
  }

  /// Resolves a list of club IDs/names into a deduplicated, human-readable list.
  static List<String> resolveClubList(
    Iterable<String> clubIdsOrNames, {
    String lang = 'en',
    Iterable<Team>? teams,
  }) {
    final seen = <String>{};
    final result = <String>[];
    final fallback = _unknownClubFallback[lang.toLowerCase()] ?? 'Club';

    for (final item in clubIdsOrNames) {
      final resolved = resolveTeamName(item, lang: lang, teams: teams);
      if (resolved == fallback && isRawTeamId(item)) continue;
      if (seen.add(resolved)) {
        result.add(resolved);
      }
    }
    return result;
  }

  /// Joins resolved club names with `, ` and never exposes raw `team_...` IDs.
  static String formatClubs(
    Iterable<String> clubIdsOrNames, {
    String lang = 'en',
    Iterable<Team>? teams,
    String? fallbackText,
  }) {
    final list = resolveClubList(clubIdsOrNames, lang: lang, teams: teams);
    if (list.isNotEmpty) return list.join(', ');
    if (fallbackText != null &&
        fallbackText.trim().isNotEmpty &&
        !isRawTeamId(fallbackText)) {
      return fallbackText.trim();
    }
    return _unknownClubFallback[lang.toLowerCase()] ?? 'Club';
  }
}
