import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/shared_prefs_provider.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../model/watchlist/watchlist_models.dart';
import '../../../../repository/watchlist/watchlist_repository.dart';
import '../../providers/watchlist_provider.dart';
import '../widgets/watchlist_widgets.dart';

/// Rename, reorder, remove stocks, or delete the watchlist.
class WatchlistEditScreen extends ConsumerStatefulWidget {
  const WatchlistEditScreen({super.key, required this.list});

  final Watchlist list;

  @override
  ConsumerState<WatchlistEditScreen> createState() => _EditState();
}

class _EditState extends ConsumerState<WatchlistEditScreen> {
  late final _name = TextEditingController(text: widget.list.name);
  late final _items = [...widget.list.items];
  final _deleted = <String>{}; // removals the server has already accepted
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(
      Future<void> Function() action, {
        required bool deleted,
      }) async {
    setState(() => _busy = true);
    final ok = await runWatchlistAction(context, action);
    if (!mounted) return;
    if (!ok) {
      setState(() => _busy = false);
      return;
    }
    ref.invalidate(watchlistsProvider);
    Navigator.pop(context, deleted);
  }

  Future<void> _save() async {
    final repo = ref.read(watchlistRepositoryProvider);
    final id = widget.list.id;
    final name = _name.text.trim();
    final kept = [for (final i in _items) i.instrumentId];
    for (final item in widget.list.items) {
      final itemId = item.instrumentId;
      if (kept.contains(itemId) || _deleted.contains(itemId)) continue;
      await repo.removeItem(id, itemId);
      _deleted.add(itemId);
    }
    if (name != widget.list.name) await repo.rename(id, name);
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(watchlistOrderKey(id), kept);
  }

  Future<void> _delete() async {
    final yes = await AppDialogs.confirm(
      context,
      title: 'Delete watchlist?',
      message: '"${widget.list.name}" will be permanently removed.',
      confirmText: 'Delete',
      icon: Icons.delete_outline,
      destructive: true,
    );
    if (!yes || !mounted) return;
    await _run(
          () => ref.read(watchlistRepositoryProvider).delete(widget.list.id),
      deleted: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: const Text('Edit Watchlist'),
        actions: [
          IconButton(
            tooltip: 'Delete watchlist',
            icon: const Icon(Icons.delete),
            onPressed: _busy ? null : _delete,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _name,
              maxLength: 40,
              decoration: const InputDecoration(counterText: ''),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: ReorderableListView.builder(
              buildDefaultDragHandles: false,
              itemCount: _items.length,
              onReorderItem: (from, to) => setState(() {
                _items.insert(to, _items.removeAt(from));
              }),
              itemBuilder: (_, i) => ListTile(
                key: ValueKey(_items[i].instrumentId),
                shape: Border(bottom: BorderSide(color: palette.divider)),
                leading: ReorderableDragStartListener(
                  index: i,
                  child: const Icon(Icons.drag_handle),
                ),
                title: Text(_items[i].name),
                trailing: IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _items.removeAt(i)),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy || _name.text.trim().isEmpty
                      ? null
                      : () => _run(_save, deleted: false),
                  child: Text(_busy ? 'Please wait…' : 'Save'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}