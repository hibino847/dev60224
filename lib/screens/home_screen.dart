import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/memo_provider.dart';
import '../providers/tag_provider.dart';
import '../widgets/memo_card.dart';
import '../widgets/tag_chip.dart';
import 'memo_edit_screen.dart';
import 'tag_management_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memosAsync = ref.watch(memoListProvider);
    final tagsAsync = ref.watch(tagListProvider);
    final selectedTagId = ref.watch(selectedTagIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('メモ帳'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.label_outline),
            tooltip: 'タグ管理',
            onPressed: () async {
              await Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => const TagManagementScreen(),
                ),
              );
              ref.read(tagListProvider.notifier).refresh();
              ref.read(memoListProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ─── Search bar ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '検索',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(searchQueryProvider.notifier).state = '';
                          ref.read(memoListProvider.notifier).refresh();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceVariant,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (value) {
                ref.read(searchQueryProvider.notifier).state = value;
                ref.read(memoListProvider.notifier).refresh();
              },
            ),
          ),

          // ─── Tag filter chips ──────────────────────────────────────────
          tagsAsync.when(
            data: (tags) {
              if (tags.isEmpty) return const SizedBox.shrink();
              return SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: const Text('すべて'),
                        selected: selectedTagId == null,
                        onSelected: (_) {
                          ref.read(selectedTagIdProvider.notifier).state = null;
                          ref.read(memoListProvider.notifier).refresh();
                        },
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    ...tags.map(
                      (tag) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: TagChip(
                          tag: tag,
                          selected: selectedTagId == tag.id,
                          onTap: () {
                            ref.read(selectedTagIdProvider.notifier).state =
                                selectedTagId == tag.id ? null : tag.id;
                            ref.read(memoListProvider.notifier).refresh();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),

          const Divider(height: 1),

          // ─── Memo list ─────────────────────────────────────────────────
          Expanded(
            child: memosAsync.when(
              data: (memos) {
                if (memos.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.note_add_outlined,
                            size: 64, color: Colors.grey[300]),
                        const SizedBox(height: 12),
                        Text(
                          'メモがありません',
                          style: TextStyle(color: Colors.grey[400], fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '＋ボタンで新規作成',
                          style: TextStyle(color: Colors.grey[400], fontSize: 13),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(top: 4, bottom: 80),
                  itemCount: memos.length,
                  itemBuilder: (context, index) {
                    final memo = memos[index];
                    return MemoCard(
                      memo: memo,
                      onTap: () async {
                        await Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => MemoEditScreen(memo: memo),
                          ),
                        );
                        ref.read(memoListProvider.notifier).refresh();
                      },
                      onDelete: () {
                        ref
                            .read(memoListProvider.notifier)
                            .deleteMemo(memo.id);
                      },
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('エラー: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => const MemoEditScreen(),
            ),
          );
          ref.read(memoListProvider.notifier).refresh();
        },
        tooltip: '新規メモ',
        child: const Icon(Icons.add),
      ),
    );
  }
}
