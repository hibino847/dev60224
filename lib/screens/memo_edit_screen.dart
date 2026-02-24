import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/memo.dart';
import '../providers/memo_provider.dart';
import '../providers/tag_provider.dart';
import '../widgets/tag_chip.dart';

class MemoEditScreen extends ConsumerStatefulWidget {
  final Memo? memo;

  const MemoEditScreen({super.key, this.memo});

  @override
  ConsumerState<MemoEditScreen> createState() => _MemoEditScreenState();
}

class _MemoEditScreenState extends ConsumerState<MemoEditScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late List<String> _selectedTagIds;
  bool _isDirty = false;

  bool get _isEditing => widget.memo != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.memo?.title ?? '');
    _bodyController = TextEditingController(text: widget.memo?.body ?? '');
    _selectedTagIds = List.from(widget.memo?.tagIds ?? []);

    _titleController.addListener(_onChanged);
    _bodyController.addListener(_onChanged);
  }

  void _onChanged() => setState(() => _isDirty = true);

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();

    if (title.isEmpty && body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('タイトルまたは本文を入力してください')),
      );
      return;
    }

    final now = DateTime.now();

    if (_isEditing) {
      final updated = widget.memo!.copyWith(
        title: title,
        body: body,
        updatedAt: now,
        tagIds: _selectedTagIds,
      );
      await ref.read(memoListProvider.notifier).updateMemo(updated);
    } else {
      final newMemo = Memo(
        id: const Uuid().v4(),
        title: title,
        body: body,
        createdAt: now,
        updatedAt: now,
        tagIds: _selectedTagIds,
      );
      await ref.read(memoListProvider.notifier).addMemo(newMemo);
    }

    if (mounted) Navigator.of(context).pop();
  }

  Future<bool> _onWillPop() async {
    if (!_isDirty) return true;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('変更を破棄'),
        content: const Text('保存せずに戻りますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('破棄'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _toggleTag(String tagId) {
    setState(() {
      _isDirty = true;
      if (_selectedTagIds.contains(tagId)) {
        _selectedTagIds.remove(tagId);
      } else {
        _selectedTagIds.add(tagId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tagsAsync = ref.watch(tagListProvider);

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final canPop = await _onWillPop();
        if (canPop && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditing ? 'メモを編集' : '新規メモ'),
          actions: [
            TextButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: const Text('保存'),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // ─── Title ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  hintText: 'タイトル',
                  border: InputBorder.none,
                ),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
                textInputAction: TextInputAction.next,
                maxLines: 1,
              ),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),

            // ─── Body ────────────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _bodyController,
                  decoration: const InputDecoration(
                    hintText: 'メモを入力…',
                    border: InputBorder.none,
                  ),
                  style: const TextStyle(fontSize: 16, height: 1.6),
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  keyboardType: TextInputType.multiline,
                ),
              ),
            ),

            // ─── Tag section ─────────────────────────────────────────────
            const Divider(height: 1),
            _buildTagSection(tagsAsync),
          ],
        ),
      ),
    );
  }

  Widget _buildTagSection(AsyncValue tagsAsync) {
    return tagsAsync.when(
      data: (tags) {
        if (tags.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'タグがありません（タグ管理から追加できます）',
              style: TextStyle(color: Colors.grey[400], fontSize: 13),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'タグ',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: tags.map((tag) {
                  final selected = _selectedTagIds.contains(tag.id);
                  return TagChip(
                    tag: tag,
                    selected: selected,
                    onTap: () => _toggleTag(tag.id),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox(
        height: 48,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
