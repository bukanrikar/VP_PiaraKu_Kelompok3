import 'dart:async';
import 'dart:convert';

import '../../domain/models/expedition.dart';
import '../../domain/models/pending_reward.dart';
import '../../domain/repositories/expedition_repository.dart';
import '../services/expedition_service.dart';
import '../services/storage_service.dart';

class ExpeditionRepositoryImpl implements ExpeditionRepository {
  ExpeditionRepositoryImpl({
    required StorageService storageService,
    required ExpeditionService expeditionService,
  }) : _storageService = storageService,
       _expeditionService = expeditionService;

  static const _storageKey = 'expedition_repository_state_v1';

  final StorageService _storageService;
  final ExpeditionService _expeditionService;
  final StreamController<List<Expedition>> _activeController =
      StreamController<List<Expedition>>.broadcast();
  final StreamController<List<PendingReward>> _pendingController =
      StreamController<List<PendingReward>>.broadcast();
  final Map<String, Future<Map<String, dynamic>>> _claimsInProgress = {};

  List<Expedition> _activeExpeditions = [];
  List<PendingReward> _pendingRewards = [];
  int _claimedRewardsCount = 0;
  bool _initialized = false;

  @override
  Future<void> init() async {
    if (_initialized) return;

    final storedState = _storageService.getString(_storageKey);
    if (storedState != null) {
      final decoded = jsonDecode(storedState);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid expedition repository state.');
      }

      _activeExpeditions = _decodeExpeditions(decoded['active']);
      _pendingRewards = _decodePendingRewards(decoded['pending']);
      final claimedCount = decoded['claimedRewardsCount'];
      if (claimedCount is! num || claimedCount < 0) {
        throw const FormatException('Invalid claimed expedition reward count.');
      }
      _claimedRewardsCount = claimedCount.toInt();
    }

    _initialized = true;
  }

  @override
  Future<List<ExpeditionDestination>> fetchDestinations() async {
    final destinations = await _expeditionService.fetchDestinations();
    return destinations
        .map(ExpeditionDestination.fromServiceMap)
        .toList(growable: false);
  }

  @override
  Stream<List<Expedition>> watchActiveExpeditions() =>
      _activeController.stream;

  @override
  List<Expedition> getActiveExpeditions() =>
      List<Expedition>.unmodifiable(_activeExpeditions);

  @override
  Stream<List<PendingReward>> watchPendingRewards() =>
      _pendingController.stream;

  @override
  List<PendingReward> getPendingRewards() =>
      List<PendingReward>.unmodifiable(_pendingRewards);

  @override
  int get claimedRewardsCount => _claimedRewardsCount;

  @override
  Future<void> addExpedition(Expedition expedition) async {
    _ensureInitialized();
    if (_activeExpeditions.any((item) => item.id == expedition.id)) {
      throw StateError('Expedition ${expedition.id} already exists.');
    }
    if (_activeExpeditions.any((item) => item.petId == expedition.petId)) {
      throw StateError('Pet ${expedition.petId} is already on an expedition.');
    }

    final nextExpeditions = [..._activeExpeditions, expedition];
    await _saveState(
      activeExpeditions: nextExpeditions,
      pendingRewards: _pendingRewards,
      claimedRewardsCount: _claimedRewardsCount,
    );
    _activeExpeditions = nextExpeditions;
    _activeController.add(getActiveExpeditions());
  }

  @override
  Future<List<Expedition>> completeFinishedExpeditions(
    int currentHour,
  ) async {
    _ensureInitialized();
    final finished = _activeExpeditions
        .where((expedition) => expedition.endHour <= currentHour)
        .toList(growable: false);
    if (finished.isEmpty) return const [];

    final pendingExpeditionIds = _pendingRewards
        .map((reward) => reward.expeditionId)
        .toSet();
    final newRewards = [
      for (final expedition in finished)
        if (!pendingExpeditionIds.contains(expedition.id))
          PendingReward(
            id: 'reward_${expedition.id}',
            expeditionId: expedition.id,
            petId: expedition.petId,
            petName: expedition.petName,
            destinationId: expedition.destinationId,
            destinationName: expedition.destinationName,
            completedAtHour: expedition.endHour,
          ),
    ];
    final nextExpeditions = _activeExpeditions
        .where((expedition) => expedition.endHour > currentHour)
        .toList(growable: false);
    final nextRewards = [..._pendingRewards, ...newRewards];

    await _saveState(
      activeExpeditions: nextExpeditions,
      pendingRewards: nextRewards,
      claimedRewardsCount: _claimedRewardsCount,
    );
    _activeExpeditions = nextExpeditions;
    _pendingRewards = nextRewards;
    _activeController.add(getActiveExpeditions());
    _pendingController.add(getPendingRewards());
    return finished;
  }

  @override
  Future<Map<String, dynamic>> claimReward(String pendingRewardId) {
    _ensureInitialized();
    final inProgress = _claimsInProgress[pendingRewardId];
    if (inProgress != null) return inProgress;

    final claim = _claimReward(pendingRewardId);
    _claimsInProgress[pendingRewardId] = claim;
    return claim.whenComplete(() {
      _claimsInProgress.remove(pendingRewardId);
    });
  }

  Future<Map<String, dynamic>> _claimReward(String pendingRewardId) async {
    final reward = _pendingRewards.cast<PendingReward?>().firstWhere(
      (item) => item?.id == pendingRewardId,
      orElse: () => null,
    );
    if (reward == null) {
      throw StateError('Pending reward $pendingRewardId does not exist.');
    }

    final result = await _expeditionService.claimReward(reward.destinationId);
    final nextRewards = _pendingRewards
        .where((item) => item.id != pendingRewardId)
        .toList(growable: false);
    final nextClaimedCount = _claimedRewardsCount + 1;
    await _saveState(
      activeExpeditions: _activeExpeditions,
      pendingRewards: nextRewards,
      claimedRewardsCount: nextClaimedCount,
    );

    _pendingRewards = nextRewards;
    _claimedRewardsCount = nextClaimedCount;
    _pendingController.add(getPendingRewards());
    return result;
  }

  Future<void> _saveState({
    required List<Expedition> activeExpeditions,
    required List<PendingReward> pendingRewards,
    required int claimedRewardsCount,
  }) async {
    final saved = await _storageService.setString(
      _storageKey,
      jsonEncode({
        'active': activeExpeditions.map((item) => item.toJson()).toList(),
        'pending': pendingRewards.map((item) => item.toJson()).toList(),
        'claimedRewardsCount': claimedRewardsCount,
      }),
    );
    if (!saved) {
      throw StateError('Failed to persist expedition repository state.');
    }
  }

  List<Expedition> _decodeExpeditions(Object? value) {
    if (value is! List) {
      throw const FormatException('Invalid active expeditions.');
    }
    return value.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid active expedition entry.');
      }
      return Expedition.fromJson(item);
    }).toList();
  }

  List<PendingReward> _decodePendingRewards(Object? value) {
    if (value is! List) {
      throw const FormatException('Invalid pending expedition rewards.');
    }
    return value.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid pending reward entry.');
      }
      return PendingReward.fromJson(item);
    }).toList();
  }

  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('ExpeditionRepositoryImpl.init() must be called first.');
    }
  }
}
