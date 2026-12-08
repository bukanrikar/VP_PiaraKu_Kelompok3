import 'package:flutter/material.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/pet.dart';
import '../viewmodels/pet_view_model.dart';
import '../widgets/feed_item_dialog.dart';
import '../widgets/pet_status_bars.dart';

/// UI-02: Main Pets & Time screen.
/// Knows only [PetViewModel] (NFR-ARS-02).
class PetScreen extends StatelessWidget {
  const PetScreen({super.key, required this.viewModel});

  final PetViewModel viewModel;

  Future<void> _onFeedPressed(BuildContext context) async {
    final feedable = viewModel.state.feedableItems;
    if (feedable.isEmpty) {
      await viewModel.feedSelectedPet(GameRules.itemIdBiskuit);
      return;
    }
    final chosenId = await FeedItemDialog.show(context, items: feedable);
    if (chosenId != null) {
      await viewModel.feedSelectedPet(chosenId);
    }
  }

  Future<void> _onAdoptPressed(BuildContext context) async {
    if (!viewModel.validateCanOpenAdoptDialog()) {
      return;
    }
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final isFree = viewModel.state.pets.isEmpty;
        return AlertDialog(
          title: Text(isFree ? 'Adopsi Gratis' : 'Adopsi Peliharaan Baru'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isFree
                    ? 'Kamu belum memiliki peliharaan. Adopsi satu peliharaan baru secara gratis!'
                    : 'Biaya adopsi: ${GameRules.adoptCost} koin.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLength: GameRules.maxPetNameLength,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama Peliharaan (1–12 karakter)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text),
              child: const Text('Adopsi'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (name != null) {
      await viewModel.adoptPet(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final state = viewModel.state;
        final snackMessage = state.snackBarMessage;
        if (snackMessage != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(snackMessage)),
            );
            viewModel.clearSnackBar();
          });
        }

        final selectedPet = state.selectedPet;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.canClaimAllowance)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AllowanceClaimCard(
                    amount: state.nextAllowanceAmount,
                    streak: state.allowanceStreak,
                    onClaim: viewModel.claimAllowance,
                  ),
                ),
              if (selectedPet == null)
                _EmptyPetsCard(
                  onAdoptFree: () => _onAdoptPressed(context),
                )
              else ...[
                _PetSelectorRow(
                  pets: state.pets,
                  selectedPetId: selectedPet.id,
                  onSelect: viewModel.selectPet,
                ),
                const SizedBox(height: 12),
                _PetDetailsCard(
                  pet: selectedPet,
                  hasBola: state.hasBola,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _onFeedPressed(context),
                      icon: const Icon(Icons.restaurant_rounded),
                      label: const Text('Beri Makan'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: viewModel.playSelectedPet,
                      icon: const Icon(Icons.sports_esports_rounded),
                      label: const Text('Main'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: viewModel.sleepSelectedPet,
                      icon: const Icon(Icons.bedtime_rounded),
                      label: const Text('Tidur (+3 jam)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: viewModel.skipOneHour,
                      icon: const Icon(Icons.fast_forward_rounded),
                      label: const Text('Lewati 1 Jam'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _onAdoptPressed(context),
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text('Adopsi'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AllowanceClaimCard extends StatelessWidget {
  const _AllowanceClaimCard({
    required this.amount,
    required this.streak,
    required this.onClaim,
  });

  final int amount;
  final int streak;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFEF3C7),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.savings_rounded, color: Color(0xFFD97706)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Uang Saku Harian Tersedia!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    streak > 0
                        ? 'Streak beruntun: $streak hari (+$amount koin)'
                        : 'Klaim hari ini untuk +$amount koin',
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: onClaim,
              child: Text('Klaim +$amount'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPetsCard extends StatelessWidget {
  const _EmptyPetsCard({required this.onAdoptFree});

  final VoidCallback onAdoptFree;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.pets_outlined, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              'Belum Ada Peliharaan',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Semua peliharaanmu sudah pergi. Kamu bisa mengadopsi satu peliharaan baru secara gratis!',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdoptFree,
              icon: const Icon(Icons.favorite_rounded),
              label: const Text('Adopsi Gratis'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PetSelectorRow extends StatelessWidget {
  const _PetSelectorRow({
    required this.pets,
    required this.selectedPetId,
    required this.onSelect,
  });

  final List<Pet> pets;
  final String selectedPetId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final pet in pets)
          ChoiceChip(
            label: Text('${pet.name} (${pet.stage.label})'),
            selected: pet.id == selectedPetId,
            onSelected: (_) => onSelect(pet.id),
          ),
      ],
    );
  }
}

class _PetDetailsCard extends StatelessWidget {
  const _PetDetailsCard({required this.pet, required this.hasBola});

  final Pet pet;
  final bool hasBola;

  Color _statusColor(PetStatus status) {
    switch (status) {
      case PetStatus.sakit:
        return Colors.red;
      case PetStatus.lapar:
        return Colors.orange;
      case PetStatus.lelah:
        return Colors.amber.shade800;
      case PetStatus.sehat:
        return Colors.teal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = _statusColor(pet.status);

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.pets_rounded,
                    size: 28,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pet.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${pet.stage.label} · Umur ${pet.ageHours} jam · CP ${pet.carePoints}',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    pet.status.label,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  pet.isOnExpedition
                      ? Icons.explore_rounded
                      : Icons.home_rounded,
                  size: 18,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 6),
                Text(
                  pet.isOnExpedition
                      ? 'Aktivitas: Sedang berekspedisi hingga Jam ${pet.expeditionEndHour}'
                      : 'Aktivitas: Di rumah',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (hasBola) ...[
                  const Spacer(),
                  const Tooltip(
                    message: 'Memiliki Bola (+25 Senang saat Main)',
                    child: Icon(Icons.sports_soccer, size: 18),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            PetStatusBars(pet: pet),
          ],
        ),
      ),
    );
  }
}
