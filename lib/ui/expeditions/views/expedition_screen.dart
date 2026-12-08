import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/expedition.dart';
import '../../../domain/models/pending_reward.dart';
import '../../../domain/models/pet.dart';
import '../../../domain/repositories/expedition_repository.dart';
import '../../../domain/repositories/game_clock_repository.dart';
import '../../../domain/repositories/pet_repository.dart';
import '../../../domain/use_cases/expeditions/claim_reward_use_case.dart';
import '../../../domain/use_cases/expeditions/start_expedition_use_case.dart';
import '../view_models/expedition_view_model.dart';

class ExpeditionTab extends StatefulWidget {
  const ExpeditionTab({
    super.key,
    required this.expeditionRepository,
    required this.petRepository,
    required this.gameClockRepository,
    required this.startExpeditionUseCase,
    required this.claimRewardUseCase,
  });

  final ExpeditionRepository expeditionRepository;
  final PetRepository petRepository;
  final GameClockRepository gameClockRepository;
  final StartExpeditionUseCase startExpeditionUseCase;
  final ClaimRewardUseCase claimRewardUseCase;

  @override
  State<ExpeditionTab> createState() => _ExpeditionTabState();
}

class _ExpeditionTabState extends State<ExpeditionTab> {
  late final ExpeditionViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = ExpeditionViewModel(
      expeditionRepository: widget.expeditionRepository,
      petRepository: widget.petRepository,
      gameClockRepository: widget.gameClockRepository,
      startExpeditionUseCase: widget.startExpeditionUseCase,
      claimRewardUseCase: widget.claimRewardUseCase,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExpeditionScreen(viewModel: _viewModel);
}

class ExpeditionScreen extends StatefulWidget {
  const ExpeditionScreen({super.key, required this.viewModel});

  final ExpeditionViewModel viewModel;

  @override
  State<ExpeditionScreen> createState() => _ExpeditionScreenState();
}

class _ExpeditionScreenState extends State<ExpeditionScreen> {
  String? _lastActionError;

  @override
  void initState() {
    super.initState();
    _lastActionError = widget.viewModel.state.actionError;
    widget.viewModel.addListener(_showActionError);
  }

  @override
  void didUpdateWidget(covariant ExpeditionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_showActionError);
      _lastActionError = widget.viewModel.state.actionError;
      widget.viewModel.addListener(_showActionError);
    }
  }

  void _showActionError() {
    final error = widget.viewModel.state.actionError;
    if (error == null) {
      _lastActionError = null;
      return;
    }
    if (error == _lastActionError) return;

    _lastActionError = error;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error),
            onVisible: widget.viewModel.clearActionError,
          ),
        );
    });
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_showActionError);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final state = widget.viewModel.state;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _petSelector(state.pets, state.selectedPetId),
            const SizedBox(height: 20),
            _sectionTitle(context, 'Destinasi'),
            if (state.isLoadingDestinations)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (state.loadError != null)
              _LoadError(
                message: state.loadError!,
                onRetry: widget.viewModel.loadDestinations,
              )
            else if (state.destinations.isEmpty)
              const _EmptyMessage(message: 'Belum ada destinasi tersedia.')
            else
              for (final destination in state.destinations)
                _destinationCard(
                  context,
                  destination,
                  state.selectedPetId != null &&
                      state.pets.any((pet) => pet.id == state.selectedPetId),
                  state.isStartingExpedition,
                ),
            const SizedBox(height: 20),
            _sectionTitle(context, 'Ekspedisi Berjalan'),
            if (state.activeExpeditions.isEmpty)
              const _EmptyMessage(message: 'Tidak ada ekspedisi berjalan.')
            else
              for (final expedition in state.activeExpeditions)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.explore),
                    title: Text(expedition.destinationName),
                    subtitle: Text(
                      '${expedition.petName} • '
                      '${expedition.remainingHours(state.currentHour)} jam tersisa',
                    ),
                    trailing: Text('Jam ${expedition.endHour}'),
                  ),
                ),
            const SizedBox(height: 20),
            _sectionTitle(context, 'Hadiah Menunggu'),
            if (state.pendingRewards.isEmpty)
              const _EmptyMessage(message: 'Belum ada hadiah untuk diklaim.')
            else
              for (final reward in state.pendingRewards)
                _pendingRewardCard(
                  reward,
                  state.claimingRewardIds.contains(reward.id),
                ),
          ],
        );
      },
    );
  }

  Widget _petSelector(List<Pet> pets, String? selectedPetId) {
    final selectedId = pets.any((pet) => pet.id == selectedPetId)
        ? selectedPetId
        : null;
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Pilih peliharaan',
        border: OutlineInputBorder(),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: selectedId,
          hint: const Text('Pilih peliharaan'),
          items: [
            for (final pet in pets)
              DropdownMenuItem<String>(
                value: pet.id,
                child: Text('${pet.name} • ${pet.stage.label}'),
              ),
          ],
          onChanged: pets.isEmpty
              ? null
              : (petId) {
                  if (petId != null) {
                    unawaited(widget.viewModel.selectPet(petId));
                  }
                },
        ),
      ),
    );
  }

  Widget _destinationCard(
    BuildContext context,
    ExpeditionDestination destination,
    bool hasSelectedPet,
    bool isStartingExpedition,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              destination.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '${destination.durationHours} jam • '
              'Tahap ${destination.minStage.label}',
            ),
            Text(
              'Energi minimum ${destination.minEnergy} • '
              'biaya ${destination.energyCost}',
            ),
            Text('Hadiah ${destination.coinMin}–${destination.coinMax} koin'),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: !hasSelectedPet || isStartingExpedition
                    ? null
                    : () => unawaited(
                        widget.viewModel.startExpedition(destination.id),
                      ),
                icon: isStartingExpedition
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.flight_takeoff),
                label: const Text('Berangkat'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pendingRewardCard(PendingReward reward, bool isClaiming) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.card_giftcard),
        title: Text(reward.destinationName),
        subtitle: Text('Ekspedisi ${reward.petName} selesai'),
        trailing: FilledButton(
          onPressed: isClaiming
              ? null
              : () => unawaited(widget.viewModel.claimReward(reward.id)),
          child: isClaiming
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Klaim'),
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(message),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(message),
    );
  }
}
