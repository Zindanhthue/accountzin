import 'dart:math';

import 'package:flutter/material.dart';

class NeonTheme {
  final String name;
  final List<Color> colors;
  const NeonTheme(this.name, this.colors);
}

const kThemes = <NeonTheme>[
  NeonTheme('Neon Xanh-Tím', [Color(0xFF00E5FF), Color(0xFFA855F7), Color(0xFFFF4081)]),
  NeonTheme('Hoàng Hôn', [Color(0xFFFFAB40), Color(0xFFFF5252), Color(0xFFE040FB)]),
  NeonTheme('Ma Trận', [Color(0xFF00E676), Color(0xFF76FF03), Color(0xFF00E5FF)]),
  NeonTheme('Đại Dương', [Color(0xFF40C4FF), Color(0xFF2979FF), Color(0xFF7C4DFF)]),
];

const kBg = Color(0xFF0B0B14);
const kPanel = Color(0xFF10101C);
const kCard = Color(0xFF181828);
const kText = Color(0xFFEEEEFA);
const kMuted = Color(0xFF8A8AAB);
const kGreen = Color(0xFF00E676);
const kAmber = Color(0xFFFFAB00);
const kRed = Color(0xFFFF5252);
const kDark = Color(0xFF001014);
const kMutedStyle = TextStyle(color: kMuted, fontSize: 12);

const kAvatarColors = <Color>[
  Color(0xFF00BCD4), Color(0xFF7C4DFF), Color(0xFFFF4081), Color(0xFFFF9100),
  Color(0xFF00C853), Color(0xFF2979FF), Color(0xFFE040FB), Color(0xFFFF5252),
];

const kCategories = <String>['Game', 'Mạng xã hội', 'Email', 'Ngân hàng', 'Làm việc', 'Khác'];
const kSorts = <String>['Mới nhất', 'Cũ nhất', 'A → Z', 'Z → A', 'Yếu nhất trước'];
const kWeekdays = <String>['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'];
const kOldDays = 180;
const kMinMaster = 8;

const kCatIcons = <String, IconData>{
  'Tất cả': Icons.apps_rounded,
  'Yêu thích': Icons.star_rounded,
  'Game': Icons.sports_esports_rounded,
  'Mạng xã hội': Icons.chat_bubble_rounded,
  'Email': Icons.mail_rounded,
  'Ngân hàng': Icons.credit_card_rounded,
  'Làm việc': Icons.work_rounded,
  'Khác': Icons.auto_awesome_rounded,
};

// ---------------------------------------------------------------- bản ghi tài khoản
typedef Item = Map<String, dynamic>;

extension ItemX on Map<String, dynamic> {
  String s(String k) => (this[k] ?? '').toString();
  String get id => s('id');
  String get service => s('service');
  String get user => s('user');
  String get pwd => s('pwd');
  String get cat => s('cat');
  String get url => s('url');
  String get note => s('note');
  String get updated => s('updated');
  bool get fav => this['fav'] == true;
}

Color avatarColor(String service) =>
    kAvatarColors[service.codeUnits.fold<int>(0, (a, b) => a + b) % kAvatarColors.length];

String initialOf(String service) =>
    service.isEmpty ? '?' : String.fromCharCode(service.runes.first).toUpperCase();

// ---------------------------------------------------------------- ngày giờ
String _p2(int n) => n.toString().padLeft(2, '0');

String nowIso() {
  final d = DateTime.now();
  return '${d.year}-${_p2(d.month)}-${_p2(d.day)} ${_p2(d.hour)}:${_p2(d.minute)}:${_p2(d.second)}';
}

DateTime? _parse(String s) => DateTime.tryParse(s.replaceFirst(' ', 'T'));

String fmtDate(String s) {
  final d = _parse(s);
  return d == null ? '—' : '${_p2(d.day)}/${_p2(d.month)}/${d.year}';
}

int ageDays(String s) {
  final d = _parse(s);
  return d == null ? 0 : DateTime.now().difference(d).inDays;
}

String newId() {
  final r = Random.secure();
  return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

// ---------------------------------------------------------------- mật khẩu
class Strength {
  final int score;
  final String label;
  final Color color;
  const Strength(this.score, this.label, this.color);
}

const _common = {
  '123456', '12345678', '123456789', '1234567890', 'password', 'password1', 'qwerty', 'qwerty123',
  'admin', 'admin123', '111111', '000000', 'abc123', 'iloveyou', 'letmein', 'matkhau', '123123',
};

Strength strengthOf(String pw) {
  const labels = ['Rất yếu', 'Yếu', 'Trung bình', 'Khá', 'Mạnh', 'Rất mạnh'];
  const colors = [
    Color(0xFFFF1744), Color(0xFFFF5252), Color(0xFFFFAB00),
    Color(0xFFC6FF00), Color(0xFF00E676), Color(0xFF00E5FF),
  ];
  var s = 0;
  if (pw.isNotEmpty && !_common.contains(pw.toLowerCase())) {
    s = (pw.length >= 8 ? 1 : 0) + (pw.length >= 12 ? 1 : 0);
    if (RegExp(r'[a-z]').hasMatch(pw) && RegExp(r'[A-Z]').hasMatch(pw)) s++;
    if (RegExp(r'[0-9]').hasMatch(pw)) s++;
    if (RegExp(r'[!-/:-@\[-`{-~]').hasMatch(pw)) s++;
    if (pw.length < 8) s = min(s, 2);
    if (pw.split('').toSet().length <= max(2, pw.length ~/ 4)) s = min(s, 1);
  }
  return Strength(s, labels[s], colors[s]);
}

String genPassword({
  int n = 16,
  bool lower = true,
  bool upper = true,
  bool digits = true,
  bool symbols = true,
}) {
  final rnd = Random.secure();
  final pools = <String>[];
  if (lower) pools.add('abcdefghijklmnopqrstuvwxyz');
  if (upper) pools.add('ABCDEFGHIJKLMNOPQRSTUVWXYZ');
  if (digits) pools.add('0123456789');
  if (symbols) pools.add('!@#\$%^&*-_?+=');
  if (pools.isEmpty) pools.add('abcdefghijklmnopqrstuvwxyz');
  final len = max(n, pools.length);
  final chars = <String>[for (final p in pools) p[rnd.nextInt(p.length)]];
  final all = pools.join();
  while (chars.length < len) {
    chars.add(all[rnd.nextInt(all.length)]);
  }
  chars.shuffle(rnd);
  return chars.join();
}

/// Làm sạch 1 bản ghi nhập từ file ngoài. Trả về null nếu không hợp lệ.
Item? cleanItem(dynamic d) {
  if (d is! Map) return null;
  String str(String k, int maxLen) {
    final v = (d[k] ?? '').toString();
    return v.length > maxLen ? v.substring(0, maxLen) : v;
  }

  final service = str('service', 100).trim();
  final pwd = str('pwd', 500);
  if (service.isEmpty || pwd.isEmpty) return null;
  final cat = kCategories.contains(d['cat']) ? d['cat'] as String : 'Khác';
  final created = str('created', 30);
  final updated = str('updated', 30);
  return {
    'id': newId(),
    'service': service,
    'user': str('user', 200).trim(),
    'pwd': pwd,
    'cat': cat,
    'url': str('url', 300).trim(),
    'note': str('note', 2000),
    'fav': d['fav'] == true,
    'created': created.isEmpty ? nowIso() : created,
    'updated': updated.isEmpty ? nowIso() : updated,
  };
}

// ---------------------------------------------------------------- ThemeData
ThemeData buildTheme(NeonTheme t) {
  final c = t.colors;
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  return base.copyWith(
    colorScheme: ColorScheme.dark(
      primary: c[0],
      onPrimary: kDark,
      secondary: c[1],
      tertiary: c[2],
      surface: kPanel,
      onSurface: kText,
      error: kRed,
    ),
    scaffoldBackgroundColor: kBg,
    textTheme: base.textTheme.apply(bodyColor: kText, displayColor: kText),
    appBarTheme: const AppBarTheme(backgroundColor: kBg, foregroundColor: kText, elevation: 0),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kPanel,
      indicatorColor: c[0].withAlpha(50),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kCard,
      labelStyle: const TextStyle(color: kMuted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c[0], width: 1.5),
      ),
    ),
  );
}
