import 'package:flutter/material.dart';

import '../../../domain/constants/game_rules.dart';
import '../viewmodels/wallet_view_model.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key, required this.viewModel});

  final WalletViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final state = viewModel.state;
        final bool unlocked =
            state.currentDay >= GameRules.allowanceFirstClaimDay;

        return Scaffold(
          appBar: AppBar(title: const Text('Dompet Koin')),
          body: Column(
            children: [
              if (state.errorMessage != null)
                _WalletBanner(
                  message: state.errorMessage!,
                  isError: true,
                  onClose: viewModel.clearMessages,
                ),
              if (state.successMessage != null)
                _WalletBanner(
                  message: state.successMessage!,
                  isError: false,
                  onClose: viewModel.clearMessages,
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.monetization_on, size: 36),
                        title: const Text('Saldo Saat Ini'),
                        subtitle: Text(
                          'Hari ke-${state.currentDay} (Jam ke-${state.currentHour})',
                        ),
                        trailing: Text(
                          '${state.balance} Koin',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Uang Saku Harian',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    unlocked
                                        ? 'Streak: ${state.currentStreak} hari • Hadiah berikutnya: +${state.nextAllowanceAmount} koin'
                                        : 'Tersedia mulai Hari 2 (Jam 24)',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed:
                                  state.canClaimAllowance && !state.isClaiming
                                  ? viewModel.claimAllowance
                                  : null,
                              child: Text(
                                !unlocked
                                    ? 'Hari 2'
                                    : (state.canClaimAllowance
                                          ? 'Klaim (+${state.nextAllowanceAmount})'
                                          : 'Sudah Diklaim'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Riwayat Transaksi (20 Terakhir)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              Expanded(
                child: state.recentTransactions.isEmpty
                    ? const Center(child: Text('Belum ada riwayat transaksi.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: state.recentTransactions.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final tx = state.recentTransactions[index];
                          final isPositive = tx.amount >= 0;

                          return ListTile(
                            title: Text(tx.description),
                            subtitle: Text('Jam ke-${tx.hour}'),
                            trailing: Text(
                              isPositive ? '+${tx.amount}' : '${tx.amount}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isPositive ? Colors.green : Colors.red,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WalletBanner extends StatelessWidget {
  const _WalletBanner({
    required this.message,
    required this.isError,
    required this.onClose,
  });

  final String message;
  final bool isError;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: isError ? Colors.red.shade100 : Colors.green.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: isError ? Colors.red.shade800 : Colors.green.shade800,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isError ? Colors.red.shade900 : Colors.green.shade900,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
    );
  }
}
