import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'edit_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  AppState get s => widget.state;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _add() => Navigator.push(context, MaterialPageRoute(builder: (_) => EditScreen(state: s)));

  void _settings() => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(state: s)));

  void _open(Item it) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPanel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => DetailSheet(state: s, item: it),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = s.palette.colors;
    final items = s.visibleItems;
    final cats = <String>['Tất cả', 'Yêu thích', ...kCategories];
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: p[0],
        foregroundColor: kDark,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Stack(
        children: [
          Positioned.fill(child: NeonBackground(show: s.bg, dim: 0.74)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 8, 0),
                  child: Row(
                    children: [
                      GradientText('ACCOUNTZIN', colors: p, size: 26),
                      const Spacer(),
                      IconButton(onPressed: _settings, icon: const Icon(Icons.settings_rounded)),
                      IconButton(onPressed: s.lock, icon: Icon(Icons.lock_rounded, color: p[2])),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill('${s.total} tài khoản', p[0]),
                      Pill('${s.strongCount} mạnh', kGreen),
                      Pill('${s.weakCount} yếu', kRed),
                      Pill('${s.dupCount} trùng', kAmber),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _search,
                    onChanged: s.setQuery,
                    decoration: InputDecoration(
                      hintText: 'Tìm theo dịch vụ, tên đăng nhập, ghi chú...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: s.query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _search.clear();
                                s.setQuery('');
                              },
                            ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: cats.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = cats[i];
                      final sel = s.category == c;
                      return ChoiceChip(
                        selected: sel,
                        showCheckmark: false,
                        avatar: Icon(kCatIcons[c], size: 16, color: sel ? kDark : kMuted),
                        label: Text('$c (${s.countFor(c)})'),
                        labelStyle: TextStyle(color: sel ? kDark : kText, fontWeight: FontWeight.w600),
                        selectedColor: p[0],
                        backgroundColor: kCard,
                        onSelected: (_) => s.setCategory(c),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 8, 0),
                  child: Row(
                    children: [
                      Text('${items.length} kết quả', style: kMutedStyle),
                      const Spacer(),
                      PopupMenuButton<String>(
                        onSelected: s.setSort,
                        color: kPanel,
                        itemBuilder: (_) => [
                          for (final o in kSorts) PopupMenuItem(value: o, child: Text(o)),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          child: Row(
                            children: [
                              const Icon(Icons.sort_rounded, size: 18, color: kMuted),
                              const SizedBox(width: 4),
                              Text(s.sort, style: kMutedStyle),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Text(
                            s.total == 0 ? 'Chưa có tài khoản nào.\nBấm "Thêm" để bắt đầu.' : 'Không tìm thấy kết quả',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: kMuted, fontSize: 15),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                          itemCount: items.length,
                          itemBuilder: (_, i) => _card(items[i]),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Item it) {
    final st = strengthOf(it.pwd);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: kCard.withAlpha(225),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _open(it),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Avatar(it.service),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(it.service,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(it.user.isEmpty ? '—' : it.user,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: kMutedStyle),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Pill(it.cat.isEmpty ? 'Khác' : it.cat, s.palette.colors[1]),
                          if (st.score <= 2) Pill('Yếu', kRed),
                          if (s.isDup(it)) Pill('Trùng', kAmber),
                          if (ageDays(it.updated) > kOldDays) Pill('Cũ', kMuted),
                        ],
                      ),
                    ],
                  ),
                ),
                if (it.fav) const Icon(Icons.star_rounded, color: kAmber),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DetailSheet extends StatefulWidget {
  final AppState state;
  final Item item;
  const DetailSheet({super.key, required this.state, required this.item});

  @override
  State<DetailSheet> createState() => _DetailSheetState();
}

class _DetailSheetState extends State<DetailSheet> {
  bool _show = false;
  AppState get s => widget.state;
  Item get it => widget.item;

  Future<void> _openUrl() async {
    var u = it.url.trim();
    if (u.isEmpty) return;
    if (!u.contains('://')) u = 'https://$u';
    final uri = Uri.tryParse(u);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      s.toast('Liên kết không hợp lệ', error: true);
      return;
    }
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      s.toast('Không mở được liên kết', error: true);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kPanel,
        title: const Text('Xóa tài khoản?'),
        content: Text('Xóa "${it.service}" khỏi két? Không hoàn tác được.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final nav = Navigator.of(context);
    nav.pop();
    await s.deleteItem(it);
  }

  void _edit() {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(MaterialPageRoute(builder: (_) => EditScreen(state: s, item: it)));
  }

  Widget _row(String label, String value, {bool secret = false, VoidCallback? onCopy, Widget? extra}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: kMutedStyle),
                const SizedBox(height: 2),
                SelectableText(
                  secret && !_show ? '•' * (value.length.clamp(6, 16)) : (value.isEmpty ? '—' : value),
                  style: const TextStyle(fontSize: 16),
                ),
                if (extra != null) ...[const SizedBox(height: 6), extra],
              ],
            ),
          ),
          if (secret)
            IconButton(
              onPressed: () => setState(() => _show = !_show),
              icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
            ),
          if (onCopy != null) IconButton(onPressed: onCopy, icon: const Icon(Icons.copy_rounded)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Avatar(it.service, size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(it.service,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  ),
                  IconButton(
                    onPressed: () => s.toggleFav(it),
                    icon: Icon(it.fav ? Icons.star_rounded : Icons.star_border_rounded,
                        color: kAmber, size: 28),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _row('Tên đăng nhập', it.user, onCopy: () => s.copy(it.user, 'Đã chép tên đăng nhập')),
              _row('Mật khẩu', it.pwd,
                  secret: true,
                  onCopy: () => s.copy(it.pwd, 'Đã chép mật khẩu', wipe: true),
                  extra: StrengthBar(password: it.pwd)),
              if (s.isDup(it))
                const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: Text('⚠ Mật khẩu này đang dùng cho nhiều tài khoản', style: TextStyle(color: kAmber)),
                ),
              if (it.url.isNotEmpty)
                _row('Liên kết', it.url, onCopy: _openUrl),
              if (it.note.isNotEmpty) _row('Ghi chú', it.note),
              Text('Cập nhật: ${fmtDate(it.updated)}   ·   Tạo: ${fmtDate(it.s('created'))}', style: kMutedStyle),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _edit,
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text('Sửa'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _delete,
                      style: OutlinedButton.styleFrom(foregroundColor: kRed),
                      icon: const Icon(Icons.delete_rounded),
                      label: const Text('Xóa'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
