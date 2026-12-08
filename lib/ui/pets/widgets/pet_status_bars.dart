import 'package:flutter/material.dart';

import '../../../domain/constants/game_rules.dart';
import '../../../domain/models/pet.dart';

/// Displays Hunger, Happiness, and Energy bars (0–100) for a [Pet].
class PetStatusBars extends StatelessWidget {
  const PetStatusBars({super.key, required this.pet});

  final Pet pet;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _StatBarRow(
          label: 'Lapar (Hunger)',
          value: pet.hunger,
          color: pet.hunger >= GameRules.sickHungerThreshold
              ? Colors.red
              : (pet.hunger >= GameRules.hungryHungerThreshold
                  ? Colors.orange
                  : Colors.teal),
          icon: Icons.restaurant,
        ),
        const SizedBox(height: 10),
        _StatBarRow(
          label: 'Senang (Happiness)',
          value: pet.happiness,
          color: pet.happiness <= GameRules.sickHappinessThreshold
              ? Colors.red
              : Colors.pink,
          icon: Icons.favorite,
        ),
        const SizedBox(height: 10),
        _StatBarRow(
          label: 'Energi (Energy)',
          value: pet.energy,
          color: pet.energy <= GameRules.tiredEnergyThreshold
              ? Colors.amber.shade700
              : Colors.blue,
          icon: Icons.bolt,
        ),
      ],
    );
  }
}

class _StatBarRow extends StatelessWidget {
  const _StatBarRow({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              '$value / ${GameRules.maxStat}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: value / GameRules.maxStat,
            minHeight: 10,
            color: color,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }
}
