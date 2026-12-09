import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../state.dart';
import '../theme.dart';
import '../vault.dart';
import '../widgets.dart';

class SettingsScreen extends StatefulWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppState get s => widget.state;

  static const _autolocks = <int, String>{0: 'Ngay lập tức', 1: '1 phút', 5: '5 phút', 15: '15 phút'};
  static const _clips = <int, String>{0: 'Không tự xóa', 10: '10 giây', 20: '20 giây', 30: '30 giây', 60: '60 giây'};

  Future<void> _toggleBio(bool on) async {
    if (!on) {
      await s.disableBiometric();
      return;
    }
    final pw = await askPassword(context, 'Bật Face ID', 'Nhập mật khẩu chủ để xác nhận');
    if (pw == null || !mounted) return;
    final err = await s.enableBiometric(pw);
    s.toast(err ?? 'Đã bật Face ID', error: err != null);
  }

  Future<void> _changeMaster() async {
    final old = await askPassword(context, 'Đổi mật khẩu chủ', 'Mật khẩu hiện tại');
    if (old == null || !mounted) return;
    final n = await askPassword(context, 'Đổi mật khẩu chủ', 'Mật khẩu mới (tối thiểu $kMinMaster ký tự)');
    if (n == null || !mounted) return;
    final n2 = await askPassword(context, 'Đổi mật khẩu chủ', 'Nhập lại mật khẩu mới');
    if (n2 == null) return;
    final err = await s.changeMaster(old, n, n2);
    s.toast(err ?? 'Đã đổi mật khẩu chủ', error: err != null);
  }

  Future<void> _export() async {
    try {
      final path = await s.vault.backupCopy();
      await Share.shareXFiles([XFile(path)], text: 'Sao lưu accountzin (đã mã hóa)');
    } catch (_) {
      s.toast('Không tạo được bản sao lưu', error: true);
    }
  }

  Future<void> _import() async {
    try {
      final r = await FilePicker.platform.pickFiles();
      final path = r?.files.single.path;
      if (path == null || !mounted) return;
      final content = await File(path).readAsString();
      if (!mounted) return;
      final pw = await askPassword(context, 'Nhập từ file sao lưu', 'Mật khẩu chủ của file đó');
      if (pw == null) return;
      final d = await Vault.parse(content, pw);
      final n = await s.mergeItems(d.items);
      s.toast('Đã nhập $n tài khoản mới');
    } on WrongPassword {
      s.toast('Sai mật khẩu của file sao lưu', error: true);
    } on BadVaultFile {
      s.toast('File không hợp lệ hoặc bị hỏng', error: true);
    } catch (_) {
      s.toast('Không đọc được file', error: true);
    }
  }

  Widget _section(String title, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(color: kCard.withAlpha(225), borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: s.palette.colors[0], fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _dropdown(String label, int value, Map<int, String> opts, void Function(int) onChanged) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: DropdownButton<int>(
        value: opts.containsKey(value) ? value : opts.keys.first,
        dropdownColor: kPanel,
        underline: const SizedBox.shrink(),
        items: [for (final e in opts.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final p = s.palette.colors;
        return Scaffold(
          appBar: AppBar(title: const Text('Cài đặt')),
          body: Stack(
            children: [
              Positioned.fill(child: NeonBackground(show: s.bg, dim: 0.82)),
              SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                  children: [
                    _section('GIAO DIỆN', [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < kThemes.length; i++)
                            ChoiceChip(
                              selected: s.themeIdx == i,
                              showCheckmark: false,
                              label: Text(kThemes[i].name),
                              labelStyle: TextStyle(
                                color: s.themeIdx == i ? kDark : kText,
                                fontWeight: FontWeight.w600,
                              ),
                              selectedColor: kThemes[i].colors[0],
                              backgroundColor: kPanel,
                              onSelected: (_) => s.setTheme(i),
                            ),
                        ],
                      ),
                      SwitchListTile(
                        value: s.bg,
                        onChanged: s.setBg,
                        activeColor: p[0],
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Hình nền'),
                      ),
                    ]),
                    _section('BẢO MẬT', [
                      _dropdown('Tự khóa khi rời app', s.autolock, _autolocks, s.setAutolock),
                      _dropdown('Tự xóa clipboard', s.clipSecs, _clips, s.setClip),
                      if (s.biometricAvailable)
                        SwitchListTile(
                          value: s.biometricEnabled,
                          onChanged: _toggleBio,
                          activeColor: p[0],
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Mở bằng Face ID / Touch ID'),
                        ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.key_rounded),
                        title: const Text('Đổi mật khẩu chủ'),
                        onTap: _changeMaster,
                      ),
                    ]),
                    _section('DỮ LIỆU', [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.upload_rounded),
                        title: const Text('Sao lưu (xuất file mã hóa)'),
                        subtitle: const Text('Lưu file vào iCloud/Files hoặc gửi cho chính mình', style: kMutedStyle),
                        onTap: _export,
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.download_rounded),
                        title: const Text('Nhập từ file sao lưu'),
                        onTap: _import,
                      ),
                    ]),
                    FilledButton.icon(
                      onPressed: s.lock,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        backgroundColor: p[2],
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.lock_rounded),
                      label: const Text('Khóa két ngay'),
                    ),
                    const SizedBox(height: 16),
                    const Center(child: Text('accountzin v4.0.0', style: kMutedStyle)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
