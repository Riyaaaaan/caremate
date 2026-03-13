import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/notification_service.dart';
import '../../models/medicine.dart';
import '../../theme/app_theme.dart';

/// 1 = Monday, 7 = Sunday
const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class AddMedicineScreen extends StatefulWidget {
  const AddMedicineScreen({super.key, this.onSaved, this.initialMedicine});

  /// When set (e.g. when shown in main shell), called after save instead of popping.
  final VoidCallback? onSaved;
  /// When set, form is in edit mode: prefilled and save updates instead of adding.
  final Medicine? initialMedicine;

  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final List<TimeOfDay> _times = [];
  /// Every day (Mon–Sun) vs custom. When true, daysOfWeek = [1..7].
  bool _everyDay = true;
  /// Selected weekdays (1 = Monday … 7 = Sunday). Used when _everyDay is false.
  final Set<int> _selectedDays = {1, 2, 3, 4, 5, 6, 7};
  bool _loading = false;
  DateTime? _startDate;
  DateTime? _endDate;
  FoodTiming _foodTiming = FoodTiming.anytime;

  @override
  void initState() {
    super.initState();
    final m = widget.initialMedicine;
    if (m != null) {
      _nameController.text = m.name;
      _dosageController.text = m.dosage;
      for (final slot in m.scheduleTimes) {
        _times.add(TimeOfDay(hour: slot.hour, minute: slot.minute));
      }
      _everyDay = m.isEveryDay;
      _selectedDays.clear();
      _selectedDays.addAll(m.daysOfWeek);
      _startDate = m.startDate;
      _endDate = m.endDate;
      _foodTiming = m.foodTiming;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) setState(() => _times.add(picked));
  }

  List<int> get _daysOfWeek {
    if (_everyDay) return [1, 2, 3, 4, 5, 6, 7];
    return _selectedDays.toList()..sort();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter medicine name')));
      return;
    }
    if (_times.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add at least one time')));
      return;
    }
    if (!_everyDay && _selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select at least one day')));
      return;
    }
    if (_startDate != null && _endDate != null && _endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('End date must be on or after start date')));
      return;
    }
    final uid = context.read<AuthService>().currentUser?.uid;
    if (uid == null) return;
    setState(() => _loading = true);

    final scheduleTimes = _times
        .map((t) => MedicineTimeSlot(hour: t.hour, minute: t.minute))
        .toList();
    final daysOfWeek = _daysOfWeek;

    final isEdit = widget.initialMedicine != null;
    final medicine = Medicine(
      id: widget.initialMedicine?.id,
      userId: uid,
      name: name,
      dosage: _dosageController.text.trim().isEmpty ? 'As prescribed' : _dosageController.text.trim(),
      scheduleTimes: scheduleTimes,
      daysOfWeek: daysOfWeek,
      isActive: widget.initialMedicine?.isActive ?? true,
      startDate: _startDate,
      endDate: _endDate,
      foodTiming: _foodTiming,
    );

    if (isEdit) {
      await NotificationService.cancelMedicineReminders(
        medicine.id,
        widget.initialMedicine!.daysOfWeek,
        widget.initialMedicine!.scheduleTimes,
      );
      await FirestoreService.updateMedicine(medicine);
      int notifId = medicine.id!.hashCode;
      for (final day in daysOfWeek) {
        for (final slot in scheduleTimes) {
          await NotificationService.scheduleMedicineReminderOnDay(
            id: notifId,
            title: 'CareMate reminder',
            body: 'Time for ${medicine.name}',
            dayOfWeek: day,
            hour: slot.hour,
            minute: slot.minute,
          );
          notifId++;
        }
      }
    } else {
      final id = await FirestoreService.addMedicine(medicine);
      int notifId = id.hashCode;
      for (final day in daysOfWeek) {
        for (final slot in scheduleTimes) {
          await NotificationService.scheduleMedicineReminderOnDay(
            id: notifId,
            title: 'CareMate reminder',
            body: 'Time for ${medicine.name}',
            dayOfWeek: day,
            hour: slot.hour,
            minute: slot.minute,
          );
          notifId++;
        }
      }
    }

    setState(() => _loading = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEdit ? 'Reminder updated' : 'Medicine added')));
    if (widget.onSaved != null) {
      widget.onSaved!();
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialMedicine != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit reminder' : 'Add medicine'),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Medicine name',
                prefixIcon: Icon(Icons.medication_liquid),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _dosageController,
              decoration: const InputDecoration(
                labelText: 'Dosage (e.g. 1 tablet)',
                prefixIcon: Icon(Icons.science_outlined),
              ),
            ),
            const SizedBox(height: 24),
            Text('Take with food', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<FoodTiming>(
              segments: const [
                ButtonSegment(value: FoodTiming.anytime, label: Text('Anytime')),
                ButtonSegment(value: FoodTiming.before, label: Text('Before food')),
                ButtonSegment(value: FoodTiming.after, label: Text('After food')),
              ],
              selected: {_foodTiming},
              onSelectionChanged: (s) => setState(() => _foodTiming = s.first),
            ),
            const SizedBox(height: 24),
            Text('Start & end date (optional)', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(_startDate == null ? 'Start date' : DateFormat.yMMMd().format(_startDate!)),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _startDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _startDate = picked);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event, size: 18),
                    label: Text(_endDate == null ? 'End date' : DateFormat.yMMMd().format(_endDate!)),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _endDate ?? _startDate ?? DateTime.now(),
                        firstDate: _startDate ?? DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _endDate = picked);
                    },
                  ),
                ),
              ],
            ),
            if (_startDate != null || _endDate != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextButton(
                  onPressed: () => setState(() {
                    _startDate = null;
                    _endDate = null;
                  }),
                  child: const Text('Clear dates'),
                ),
              ),
            const SizedBox(height: 24),
            Text('Frequency (days)', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Every day')),
                      ButtonSegment(value: false, label: Text('Choose days')),
                    ],
                    selected: {_everyDay},
                    onSelectionChanged: (s) => setState(() => _everyDay = s.first),
                  ),
                ),
              ],
            ),
            if (!_everyDay) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(7, (i) {
                  final day = i + 1;
                  final selected = _selectedDays.contains(day);
                  return FilterChip(
                    label: Text(_dayLabels[i]),
                    selected: selected,
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _selectedDays.add(day);
                        } else {
                          _selectedDays.remove(day);
                        }
                      });
                    },
                    selectedColor: AppTheme.primary.withValues(alpha: 0.3),
                  );
                }),
              ),
            ],
            const SizedBox(height: 24),
            Text('Reminder times', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._times.map((t) => Chip(
                      label: Text(DateFormat.jm().format(DateTime(2000, 1, 1, t.hour, t.minute))),
                      onDeleted: () => setState(() => _times.remove(t)),
                    )),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 20),
                  label: const Text('Add time'),
                  onPressed: _pickTime,
                ),
              ],
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _loading ? null : _save,
              child: _loading ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(isEdit ? 'Update' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
