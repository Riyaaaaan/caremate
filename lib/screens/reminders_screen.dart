import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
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
                child: ListTile(
                  leading: const Icon(Icons.medication_liquid, color: AppTheme.primary),
                  title: Text(m.name),
                  subtitle: Text(
                    '${m.daysDisplay} • ${m.scheduleTimes.map((s) => DateFormat.jm().format(DateTime(2000, 1, 1, s.hour, s.minute))).join(', ')}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        padding: EdgeInsets.zero,
                        onSelected: (value) async {
                          if (value == 'edit') {
                            context.push('/medicine/edit', extra: m);
                          } else if (value == 'delete') {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Delete reminder'),
                                content: Text('Remove "${m.name}" from your reminders?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(ctx).pop(false),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.of(ctx).pop(true),
                                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true && context.mounted) {
                              if (m.id != null) {
                                await NotificationService.cancelMedicineReminders(
                                  m.id,
                                  m.daysOfWeek,
                                  m.scheduleTimes,
                                );
                                await FirestoreService.deleteMedicine(m.id!);
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Reminder deleted')),
                                );
                              }
                            }
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 20), SizedBox(width: 12), Text('Edit')])),
                          const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, size: 20), SizedBox(width: 12), Text('Delete')])),
                        ],
                      ),
                      Switch(
                        value: m.isActive,
                        onChanged: (v) async {
                          await FirestoreService.updateMedicine(m.copyWith(isActive: v));
                          if (v) {
                            await NotificationService.scheduleMedicineRemindersUpcoming(m.copyWith(isActive: true));
                          } else if (m.id != null) {
                            await NotificationService.cancelMedicineReminders(m.id, m.daysOfWeek, m.scheduleTimes);
                          }
                        },
                      ),
                    ],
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
