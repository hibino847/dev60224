import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database_helper.dart';
import '../models/tag.dart';

final tagListProvider =
    AsyncNotifierProvider<TagListNotifier, List<Tag>>(TagListNotifier.new);

class TagListNotifier extends AsyncNotifier<List<Tag>> {
  final _db = DatabaseHelper();

  @override
  Future<List<Tag>> build() async {
    return _db.getAllTags();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_db.getAllTags);
  }

  Future<void> addTag(Tag tag) async {
    await _db.insertTag(tag);
    await refresh();
  }

  Future<void> deleteTag(String id) async {
    await _db.deleteTag(id);
    await refresh();
  }
}
