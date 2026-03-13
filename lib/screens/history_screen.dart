import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/medicine_log.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthService>().currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Medicine history'),
      ),
      body: StreamBuilder<List<MedicineLog>>(
        stream: FirestoreService.medicineLogsStream(uid),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data!;
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.onSurfaceVariant.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.history_rounded, size: 56, color: AppTheme.onSurfaceVariant.withValues(alpha: 0.6)),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'No history yet',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Logs will appear when you track doses',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final log = list[i];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (log.taken ? AppTheme.success : AppTheme.error).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: (log.taken ? AppTheme.success : AppTheme.error).withValues(alpha: 0.3)),
                    ),
                    child: Icon(
                      log.taken ? Icons.check_circle_rounded : Icons.cancel_rounded,
                      color: log.taken ? AppTheme.success : AppTheme.error,
                      size: 24,
                    ),
                  ),
                  title: Text(
                    log.medicineName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${DateFormat.yMMMd().format(log.scheduledAt)} ${DateFormat.jm().format(log.scheduledAt)}'
                      '${log.taken && log.takenAt != null ? ' • Taken ${DateFormat.jm().format(log.takenAt!)}' : ''}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.onSurfaceVariant),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
