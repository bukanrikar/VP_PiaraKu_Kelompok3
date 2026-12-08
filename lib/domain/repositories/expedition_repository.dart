import 'dart:async';

import '../models/expedition.dart';
import '../models/pending_reward.dart';

/// Inter-module contract owning expedition destinations, active expeditions,
/// and pending rewards (NFR-ARS-06, NFR-ARS-07).
/// Implemented by Member 3 (`ExpeditionRepositoryImpl`).
abstract class ExpeditionRepository {
  Future<void> init();

  Future<List<ExpeditionDestination>> fetchDestinations();

  Stream<List<Expedition>> watchActiveExpeditions();
  List<Expedition> getActiveExpeditions();

  Stream<List<PendingReward>> watchPendingRewards();
  List<PendingReward> getPendingRewards();

  int get claimedRewardsCount;

  Future<void> addExpedition(Expedition expedition);

  /// FR-WKT-02 step 5 & FR-EKS-04: marks expeditions with endHour <= [currentHour]
  /// as finished, creates PendingReward entries, and returns completed expeditions.
  Future<List<Expedition>> completeFinishedExpeditions(int currentHour);

  Future<Map<String, dynamic>> claimReward(String pendingRewardId);
}
