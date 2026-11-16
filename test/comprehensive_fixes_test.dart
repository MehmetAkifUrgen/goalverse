import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:football_tic_tac_toe/core/utils/team_name_resolver.dart';
import 'package:football_tic_tac_toe/data/models/freezed/entity_models.dart';
import 'package:football_tic_tac_toe/data/repositories/answer_validator_repository.dart';
import 'package:football_tic_tac_toe/data/repositories/web_data_store.dart';
import 'package:football_tic_tac_toe/features/game/engine/board_generator.dart';
import 'package:football_tic_tac_toe/features/game/engine/game_engine.dart';
import 'package:football_tic_tac_toe/features/game/engine/score_calculator.dart';

class _FakeAnswerValidator implements AnswerValidatorRepository {
  final Set<String> acceptedPlayerIds;

  _FakeAnswerValidator(this.acceptedPlayerIds);

  @override
  Future<List<String>> getPlayersForTeamPair(
    String teamIdA,
    String teamIdB,
  ) async {
    return acceptedPlayerIds.toList();
  }

  @override
  Future<bool> isPlayerInTeamPair(
    String playerId,
    String teamIdA,
    String teamIdB,
  ) async {
    return acceptedPlayerIds.contains(playerId);
  }
}

GeneratedBoard _sampleBoard() {
  final rowTeams = [
    Team(id: 'team_281', name: 'Manchester City', normalizedName: 'manchester city'),
    Team(id: 'team_418', name: 'Real Madrid', normalizedName: 'real madrid'),
    Team(id: 'team_131', name: 'FC Barcelona', normalizedName: 'fc barcelona'),
  ];
  final colTeams = [
    Team(id: 'team_141', name: 'Galatasaray', normalizedName: 'galatasaray'),
    Team(id: 'team_27', name: 'Bayern Munich', normalizedName: 'bayern munich'),
    Team(id: 'team_631', name: 'Chelsea', normalizedName: 'chelsea'),
  ];
  return GeneratedBoard(
    boardId: 'test-board-1',
    boardVersion: 1,
    rowTeams: rowTeams,
    colTeams: colTeams,
    difficulty: Difficulty.easy,
    minValidPlayersPerCell: 1,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. GameEngine Pass & Draw Mechanics', () {
    test('Pass only ends current player turn, never ends round or match', () {
      final engine = GameEngine(
        board: _sampleBoard(),
        answerValidator: _FakeAnswerValidator({'player_0067'}),
        scoreCalculator: ScoreCalculator(),
        participantUserIds: ['p1', 'p2'],
        localPlayerId: 'p1',
        totalRounds: 3,
      );
      engine.startGame();

      expect(engine.state.currentTurnUserId, 'p1');
      final res = engine.passTurn(byUserId: 'p1');
      expect(res.valid, isTrue);
      expect(engine.state.status, GameStatus.playing);
      expect(engine.state.isRoundSummary, isFalse);
      expect(engine.state.roundNumber, 1);
      expect(engine.state.currentTurnUserId, 'p2');
    });

    test('Accepted draw in round 1 of 3-round series ends round, not match', () {
      final engine = GameEngine(
        board: _sampleBoard(),
        answerValidator: _FakeAnswerValidator({'player_0067'}),
        scoreCalculator: ScoreCalculator(),
        participantUserIds: ['p1', 'p2'],
        localPlayerId: 'p1',
        totalRounds: 3,
      );
      engine.startGame();

      expect(engine.offerDraw(byUserId: 'p1').valid, isTrue);
      expect(engine.respondToDrawOffer(accept: true, byUserId: 'p2').valid, isTrue);

      expect(engine.state.status, GameStatus.playing);
      expect(engine.state.isRoundSummary, isTrue);
      expect(engine.state.lastRoundWinnerId, 'draw');
      expect(engine.state.roundNumber, 1);

      engine.startNextRound(_sampleBoard());
      expect(engine.state.status, GameStatus.playing);
      expect(engine.state.isRoundSummary, isFalse);
      expect(engine.state.roundNumber, 2);
      expect(engine.state.drawOffer, isNull);
    });

    test('Accepted draw in final round ends match cleanly as draw', () {
      final engine = GameEngine(
        board: _sampleBoard(),
        answerValidator: _FakeAnswerValidator({'player_0067'}),
        scoreCalculator: ScoreCalculator(),
        participantUserIds: ['p1', 'p2'],
        localPlayerId: 'p1',
        totalRounds: 1,
      );
      engine.startGame();

      expect(engine.offerDraw(byUserId: 'p1').valid, isTrue);
      expect(engine.respondToDrawOffer(accept: true, byUserId: 'p2').valid, isTrue);

      expect(engine.state.status, GameStatus.draw);
      expect(engine.state.isRoundSummary, isFalse);
    });

    test('Real 3-in-a-row win condition ends round and awards win', () async {
      final engine = GameEngine(
        board: _sampleBoard(),
        answerValidator: _FakeAnswerValidator({
          'p_a',
          'p_b',
          'p_c',
          'p_d',
          'p_e',
        }),
        scoreCalculator: ScoreCalculator(),
        participantUserIds: ['p1', 'p2'],
        localPlayerId: 'p1',
        totalRounds: 1,
      );
      engine.startGame();

      // p1: (0,0)=0, p2: (1,0)=3, p1: (0,1)=1, p2: (1,1)=4, p1: (0,2)=2 -> win!
      expect(
        (await engine.submitAnswer(byUserId: 'p1', cellIndex: 0, playerId: 'p_a')).valid,
        isTrue,
      );
      expect(
        (await engine.submitAnswer(byUserId: 'p2', cellIndex: 3, playerId: 'p_b')).valid,
        isTrue,
      );
      expect(
        (await engine.submitAnswer(byUserId: 'p1', cellIndex: 1, playerId: 'p_c')).valid,
        isTrue,
      );
      expect(
        (await engine.submitAnswer(byUserId: 'p2', cellIndex: 4, playerId: 'p_d')).valid,
        isTrue,
      );
      expect(
        (await engine.submitAnswer(byUserId: 'p1', cellIndex: 2, playerId: 'p_e')).valid,
        isTrue,
      );

      expect(engine.state.status, GameStatus.won);
      expect(engine.state.winnerUserId, 'p1');
    });
  });

  group('2. TeamNameResolver Zero Raw ID Leaks', () {
    test('All 30 known team IDs resolve to real club names', () {
      const ids = [
        'team_418', 'team_131', 'team_985', 'team_5', 'team_46', 'team_506',
        'team_27', 'team_11', 'team_631', 'team_31', 'team_583', 'team_281',
        'team_13', 'team_16', 'team_148', 'team_141', 'team_36', 'team_114',
        'team_610', 'team_294', 'team_720', 'team_336', 'team_12', 'team_6195',
        'team_162', 'team_1041', 'team_244', 'team_15', 'team_368', 'team_1049',
      ];
      for (final id in ids) {
        final resolvedEn = TeamNameResolver.resolveTeamName(id, lang: 'en');
        final resolvedTr = TeamNameResolver.resolveTeamName(id, lang: 'tr');
        expect(TeamNameResolver.isRawTeamId(resolvedEn), isFalse, reason: id);
        expect(TeamNameResolver.isRawTeamId(resolvedTr), isFalse, reason: id);
        expect(resolvedEn.startsWith('team_'), isFalse);
      }
      expect(TeamNameResolver.resolveTeamName('team_27', lang: 'tr'), 'Bayern Münih');
      expect(TeamNameResolver.resolveTeamName('team_27', lang: 'en'), 'Bayern Munich');
      expect(TeamNameResolver.resolveTeamName('team_27', lang: 'de'), 'FC Bayern München');
    });

    test('Unknown team_999999 never leaks raw ID', () {
      expect(TeamNameResolver.resolveTeamName('team_999999', lang: 'tr'), 'Kulüp');
      expect(TeamNameResolver.resolveTeamName('team_999999', lang: 'en'), 'Club');
    });
  });

  group('3. Dataset, İlkay Gündoğan & Normalization', () {
    test('Manchester City x Galatasaray accepts İlkay Gündoğan across diacritics', () async {
      await WebDataStore.instance.init();

      final players = WebDataStore.instance.players;
      expect(players.length, greaterThanOrEqualTo(417));

      final gundogan = players.firstWhere((p) => p.id == 'player_0067');
      expect(gundogan.clubs, contains('team_281'));
      expect(gundogan.clubs, contains('team_141'));

      expect(
        await WebDataStore.instance.answerRepo.isPlayerInTeamPair(
          'player_0067',
          'team_281',
          'team_141',
        ),
        isTrue,
      );
      expect(
        await WebDataStore.instance.answerRepo.isPlayerInTeamPair(
          'player_0067',
          'team_141',
          'team_281',
        ),
        isTrue,
      );

      // Search normalization variants
      for (final q in ['İlkay Gündoğan', 'Ilkay Gundogan', 'İlkay Gundogan', 'ilkay gundogan']) {
        final hits = await WebDataStore.instance.playerRepo.searchPlayers(q);
        expect(hits.any((p) => p.id == 'player_0067'), isTrue, reason: 'Query failed: $q');
      }

      // Reject player who never played for both Man City & Galatasaray (e.g. Lionel Messi)
      final messi = players.firstWhere(
        (p) => p.name.toLowerCase().contains('lionel messi'),
      );
      expect(
        await WebDataStore.instance.answerRepo.isPlayerInTeamPair(
          messi.id,
          'team_281',
          'team_141',
        ),
        isFalse,
      );
    });
  });

  group('4. Localization ARB Parity', () {
    test('All 6 ARB files share identical non-empty translation keys', () {
      const langs = ['en', 'tr', 'de', 'es', 'fr', 'it'];
      final keySets = <String, Set<String>>{};

      for (final lang in langs) {
        final raw = File('lib/l10n/app_$lang.arb').readAsStringSync();
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final keys = map.keys.where((k) => !k.startsWith('@')).toSet();
        for (final k in keys) {
          if (lang == 'tr' && k == 'termsAcceptPrefix') continue;
          expect(
            (map[k] as String).trim(),
            isNotEmpty,
            reason: 'Empty translation for $k in $lang',
          );
        }
        keySets[lang] = keys;
      }

      final enKeys = keySets['en']!;
      for (final lang in langs.where((l) => l != 'en')) {
        expect(keySets[lang], equals(enKeys), reason: 'Key mismatch in $lang');
      }
    });
  });
}
