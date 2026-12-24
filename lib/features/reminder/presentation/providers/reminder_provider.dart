import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/reminder_entity.dart';
import '../../data/datasources/reminder_datasource.dart';
import '../../data/models/reminder_model.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/data/datasources/auth_remote_datasource.dart';
import '../../../../core/utils/mock_datasources.dart';
import '../../../pet_management/presentation/providers/pet_provider.dart';
import '../../../../core/services/notification_service.dart';

final reminderDataSourceProvider = Provider<ReminderDataSource>((ref) {
  if (AuthRemoteDataSourceImpl.mockUserUid != null) {
    return MockReminderDataSource();
  }
  return ReminderDataSourceImpl(firestore: ref.watch(firestoreProvider));
});

class ReminderController extends AsyncNotifier<List<ReminderEntity>> {
  ReminderDataSource get _ds => ref.read(reminderDataSourceProvider);

  @override
  Future<List<ReminderEntity>> build() async {
    ref.watch(authStateProvider);
    
    final pets = ref.watch(petControllerProvider).value ?? [];
    final List<ReminderEntity> allReminders = [];
    
    if (pets.isNotEmpty) {
      for (final pet in pets) {
        try {
          final list = await _ds.getReminders(pet.petId);
          allReminders.addAll(list);
        } catch (e) {
          debugPrint('Error getting reminders for pet ${pet.petId}: $e');
        }
      }
    }

    allReminders.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return allReminders;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final pets = ref.read(petControllerProvider).value ?? [];
      final List<ReminderEntity> allReminders = [];
      for (final pet in pets) {
        final list = await _ds.getReminders(pet.petId);
        allReminders.addAll(list);
      }
      allReminders.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      state = AsyncValue.data(allReminders);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> add(ReminderModel r) async {
    try {
      final added = await _ds.addReminder(r);
      final list = <ReminderEntity>[...(state.value ?? []), added];
      list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      state = AsyncValue.data(list);

      if (added.dateTime.isAfter(DateTime.now())) {
        await _scheduleNotification(added);
      }
      return true;
    } catch (e) {
      debugPrint('Error adding reminder: $e');
      return false;
    }
  }

  Future<void> _scheduleNotification(ReminderModel r) async {
    await NotificationService.schedule(
      id: r.reminderId.hashCode,
      title: r.title,
      body: 'Đến giờ ${r.type.toLowerCase()} cho ${r.petName} rồi!',
      dateTime: r.dateTime,
    );
  }

  Future<void> toggleDone(String reminderId, bool isDone) async {
    try {
      await _ds.toggleDone(reminderId, isDone);
      if (isDone) {
        await NotificationService.cancel(reminderId.hashCode);
      }
      state = AsyncValue.data(
        (state.value ?? []).map((r) {
          if (r.reminderId == reminderId) {
            return ReminderModel(
              reminderId: r.reminderId, petId: r.petId, petName: r.petName,
              title: r.title, type: r.type, dateTime: r.dateTime,
              isRepeat: r.isRepeat, repeatUnit: r.repeatUnit, repeatValue: r.repeatValue,
              isDone: isDone, note: r.note,
            );
          }
          return r;
        }).toList(),
      );
    } catch (e) {
      debugPrint('Error toggling reminder: $e');
    }
  }

  Future<bool> delete(String reminderId) async {
    try {
      await _ds.deleteReminder(reminderId);
      await NotificationService.cancel(reminderId.hashCode);
      state = AsyncValue.data(
        (state.value ?? []).where((r) => r.reminderId != reminderId).toList(),
      );
      return true;
    } catch (e) {
      debugPrint('Error deleting reminder: $e');
      return false;
    }
  }
}

final reminderControllerProvider =
    AsyncNotifierProvider<ReminderController, List<ReminderEntity>>(ReminderController.new);

/// Provider lọc reminder sắp tới (trong 7 ngày, chưa done)
final upcomingRemindersProvider = Provider<List<ReminderEntity>>((ref) {
  final reminders = ref.watch(reminderControllerProvider).value ?? [];
  final now = DateTime.now();
  final cutoff = now.add(const Duration(days: 7));
  return reminders
      .where((r) => !r.isDone && r.dateTime.isAfter(now) && r.dateTime.isBefore(cutoff))
      .toList()
    ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
});
