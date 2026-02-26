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
      appBar: AppBar(
        title: const Text('Medicine history'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('No history yet', style: Theme.of(context).textTheme.titleLarge),
                  Text('Logs will appear when you track doses', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600])),
                ],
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
                  leading: Icon(
                    log.taken ? Icons.check_circle : Icons.cancel,
                    color: log.taken ? AppTheme.success : AppTheme.error,
                  ),
                  title: Text(log.medicineName),
                  subtitle: Text(
                    '${DateFormat.yMMMd().format(log.scheduledAt)} ${DateFormat.jm().format(log.scheduledAt)}'
                    '${log.taken && log.takenAt != null ? ' • Taken ${DateFormat.jm().format(log.takenAt!)}' : ''}',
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
