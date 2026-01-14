import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/reminder_provider.dart';
import '../providers/sop_provider.dart';
import '../models/sop_reminder.dart';
import '../utils/constants.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    await Future.wait([
      context.read<ReminderProvider>().loadReminders(),
      context.read<SopProvider>().loadSops(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final reminderProvider = context.watch<ReminderProvider>();
    final sopProvider = context.watch<SopProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pengingat SOP')),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: reminderProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : reminderProvider.reminders.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: AppConstants.spacingM),
                    Text(
                      'Belum ada pengingat',
                      style: TextStyle(
                        fontSize: AppConstants.fontL,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingS),
                    Text(
                      'Atur pengingat untuk SOP yang perlu dijalankan secara rutin',
                      style: TextStyle(
                        fontSize: AppConstants.fontM,
                        color: Colors.grey[500],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(AppConstants.spacingM),
                itemCount: reminderProvider.reminders.length,
                itemBuilder: (context, index) {
                  final reminder = reminderProvider.reminders[index];
                  final sop = sopProvider.getSopById(reminder.sopId);

                  return Card(
                    margin: const EdgeInsets.only(
                      bottom: AppConstants.spacingM,
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: reminder.enabled
                            ? Colors.blue
                            : Colors.grey,
                        child: Icon(
                          reminder.enabled
                              ? Icons.notifications_active
                              : Icons.notifications_off,
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        sop?.title ?? 'SOP tidak ditemukan',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule,
                                size: 16,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${reminder.frequency.displayName} - ${reminder.time}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                          if (!reminder.enabled)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Nonaktif',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: reminder.enabled,
                            onChanged: (value) {
                              context.read<ReminderProvider>().toggleReminder(
                                reminder.id!,
                                value,
                              );
                            },
                          ),
                          PopupMenuButton(
                            icon: const Icon(Icons.more_vert),
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit),
                                    SizedBox(width: 8),
                                    Text('Edit'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete, color: Colors.red),
                                    SizedBox(width: 8),
                                    Text(
                                      'Hapus',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            onSelected: (value) async {
                              if (value == 'edit') {
                                await _editReminder(reminder);
                              } else if (value == 'delete') {
                                await _deleteReminder(reminder.id!);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _editReminder(SopReminder reminder) async {
    TimeOfDay? selectedTime;
    ReminderFrequency? selectedFrequency = reminder.frequency;

    final timeParts = reminder.time.split(':');
    selectedTime = TimeOfDay(
      hour: int.parse(timeParts[0]),
      minute: int.parse(timeParts[1]),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Pengingat'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<ReminderFrequency>(
                value: selectedFrequency,
                decoration: const InputDecoration(
                  labelText: 'Frekuensi',
                  border: OutlineInputBorder(),
                ),
                items: ReminderFrequency.values.map((freq) {
                  return DropdownMenuItem(
                    value: freq,
                    child: Text(freq.displayName),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedFrequency = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Waktu'),
                subtitle: Text(selectedTime!.format(context)),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: selectedTime!,
                  );
                  if (time != null) {
                    setState(() {
                      selectedTime = time;
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true &&
        selectedTime != null &&
        selectedFrequency != null) {
      final timeString =
          '${selectedTime!.hour.toString().padLeft(2, '0')}:${selectedTime!.minute.toString().padLeft(2, '0')}';

      final updatedReminder = reminder.copyWith(
        frequency: selectedFrequency,
        time: timeString,
      );

      await context.read<ReminderProvider>().updateReminder(updatedReminder);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengingat berhasil diperbarui')),
        );
      }
    }
  }

  Future<void> _deleteReminder(int reminderId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Pengingat'),
        content: const Text('Yakin ingin menghapus pengingat ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await context.read<ReminderProvider>().deleteReminder(reminderId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengingat berhasil dihapus')),
        );
      }
    }
  }
}
