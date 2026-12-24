import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/vaccine_entity.dart';
import '../../data/datasources/vaccine_datasource.dart';
import '../../data/models/vaccine_model.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/data/datasources/auth_remote_datasource.dart';
import '../../../../core/utils/mock_datasources.dart';

final vaccineDataSourceProvider = Provider<VaccineDataSource>((ref) {
  if (AuthRemoteDataSourceImpl.mockUserUid != null) {
    return MockVaccineDataSource();
  }
  return VaccineDataSourceImpl(firestore: ref.watch(firestoreProvider));
});

class VaccineController extends AsyncNotifier<List<VaccineEntity>> {
  final String arg;
  VaccineController(this.arg);

  VaccineDataSource get _ds => ref.read(vaccineDataSourceProvider);

  @override
  Future<List<VaccineEntity>> build() async {
    return _ds.getVaccines(arg);
  }

  Future<bool> add(VaccineModel v) async {
    try {
      final added = await _ds.addVaccine(v);
      final list = <VaccineEntity>[...(state.value ?? []), added];
      list.sort((a, b) => b.date.compareTo(a.date));
      state = AsyncValue.data(list);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> delete(String vaccineId) async {
    try {
      await _ds.deleteVaccine(arg, vaccineId);
      state = AsyncValue.data(
        (state.value ?? []).where((v) => v.vaccineId != vaccineId).toList(),
      );
      return true;
    } catch (e) {
      return false;
    }
  }
}

final vaccineControllerProvider =
    AsyncNotifierProvider.family<VaccineController, List<VaccineEntity>, String>(
        VaccineController.new);
