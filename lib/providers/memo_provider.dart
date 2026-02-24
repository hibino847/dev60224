import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_helper.dart';
import '../models/memo.dart';

// ─── Search / Filter state ───────────────────────────────────────────────────

final searchQueryProvider = StateProvider<String>((ref) => '');
final selectedTagIdProvider = StateProvider<String?>((ref) => null);

// ─── Memo list ───────────────────────────────────────────────────────────────

final memoListProvider =
    AsyncNotifierProvider<MemoListNotifier, List<Memo>>(MemoListNotifier.new);

class MemoListNotifier extends AsyncNotifier<List<Memo>> {
  final _db = DatabaseHelper();

  @override
  Future<List<Memo>> build() async {
    return _loadMemos();
  }

  Future<List<Memo>> _loadMemos() async {
    final query = ref.read(searchQueryProvider);
    final tagId = ref.read(selectedTagIdProvider);
    return _db.getAllMemos(
      searchQuery: query.isEmpty ? null : query,
      filterTagId: tagId,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_loadMemos);
  }

  Future<void> addMemo(Memo memo) async {
    await _db.insertMemo(memo);
    await refresh();
  }

  Future<void> updateMemo(Memo memo) async {
    await _db.updateMemo(memo);
    await refresh();
  }

  Future<void> deleteMemo(String id) async {
    await _db.deleteMemo(id);
    await refresh();
  }
}
