import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/medicine.dart';
import '../theme/app_theme.dart';
import 'package:intl/intl.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthService>().currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Medicine>>(
        stream: FirestoreService.medicinesStream(uid),
        builder: (context, snap) {
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text('No reminders yet', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text('Add medicines to get reminders', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[600])),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            itemCount: list.length,
            itemBuilder: (context, i) {
              final m = list[i];
              return Card(
                child: SwitchListTile(
                  secondary: const Icon(Icons.medication_liquid, color: AppTheme.primary),
                  title: Text(m.name),
                  subtitle: Text(
                    '${m.daysDisplay} • ${m.scheduleTimes.map((s) => DateFormat.jm().format(DateTime(2000, 1, 1, s.hour, s.minute))).join(', ')}',
                  ),
                  value: m.isActive,
                  onChanged: (v) async {
                    await FirestoreService.updateMedicine(m.copyWith(isActive: v));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
