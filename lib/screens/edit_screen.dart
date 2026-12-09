import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class EditScreen extends StatefulWidget {
  final AppState state;
  final Item? item;
  const EditScreen({super.key, required this.state, this.item});

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late final TextEditingController _service;
  late final TextEditingController _user;
  late final TextEditingController _pwd;
  late final TextEditingController _url;
  late final TextEditingController _note;
  late String _cat;
  late bool _fav;
  bool _show = false;
  double _len = 16;
  String? _err;

  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    _service = TextEditingController(text: it?.service ?? '');
    _user = TextEditingController(text: it?.user ?? '');
    _pwd = TextEditingController(text: it?.pwd ?? '');
    _url = TextEditingController(text: it?.url ?? '');
    _note = TextEditingController(text: it?.note ?? '');
    final c = it?.cat ?? '';
    _cat = kCategories.contains(c) ? c : 'Khác';
    _fav = it?.fav ?? false;
  }

  @override
  void dispose() {
    _service.dispose();
    _user.dispose();
    _pwd.dispose();
    _url.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final service = _service.text.trim();
    if (service.isEmpty) {
      setState(() => _err = 'Hãy nhập tên dịch vụ');
      return;
    }
    if (_pwd.text.isEmpty) {
      setState(() => _err = 'Hãy nhập mật khẩu');
      return;
    }
    final old = widget.item;
    final now = nowIso();
    final Item data = {
      'id': old?.id.isNotEmpty == true ? old!.id : newId(),
      'service': service,
      'user': _user.text.trim(),
      'pwd': _pwd.text,
      'cat': _cat,
      'url': _url.text.trim(),
      'note': _note.text,
      'fav': _fav,
      'created': (old?.s('created').isNotEmpty ?? false) ? old!.s('created') : now,
      'updated': now,
    };
    final nav = Navigator.of(context);
    await s.saveItem(data);
    if (mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = s.palette.colors;
    return Scaffold(
      appBar: AppBar(title: Text(widget.item == null ? 'Thêm tài khoản' : 'Sửa tài khoản')),
      body: Stack(
        children: [
          Positioned.fill(child: NeonBackground(show: s.bg, dim: 0.8)),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
              children: [
                TextField(
                  controller: _service,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Dịch vụ (VD: Roblox, Gmail)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _user,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Tên đăng nhập / email'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pwd,
                  obscureText: !_show,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu',
                    suffixIcon: IconButton(
                      icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                      onPressed: () => setState(() => _show = !_show),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                StrengthBar(password: _pwd.text),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text('Độ dài: ${_len.round()}', style: kMutedStyle),
                    Expanded(
                      child: Slider(
                        value: _len,
                        min: 8,
                        max: 32,
                        divisions: 24,
                        activeColor: p[0],
                        onChanged: (v) => setState(() => _len = v),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => setState(() {
                        _pwd.text = genPassword(n: _len.round());
                        _show = true;
                      }),
                      icon: const Icon(Icons.casino_rounded, size: 18),
                      label: const Text('Tạo'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _cat,
                  dropdownColor: kPanel,
                  decoration: const InputDecoration(labelText: 'Danh mục'),
                  items: [for (final c in kCategories) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setState(() => _cat = v ?? 'Khác'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Liên kết (không bắt buộc)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _note,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Ghi chú (không bắt buộc)'),
                ),
                SwitchListTile(
                  value: _fav,
                  onChanged: (v) => setState(() => _fav = v),
                  activeColor: p[0],
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Yêu thích ⭐'),
                ),
                if (_err != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(_err!, style: const TextStyle(color: kRed)),
                  ),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('LƯU', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
