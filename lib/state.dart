import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';
import 'vault.dart';

final navKey = GlobalKey<NavigatorState>();
final messengerKey = GlobalKey<ScaffoldMessengerState>();

class AppState extends ChangeNotifier {
  final vault = Vault();
  late SharedPreferences prefs;

  bool hasVault = false;
  bool get unlocked => vault.unlocked;

  // ---- cài đặt
  int themeIdx = 0;
  int autolock = 1; // phút khi ra khỏi app; 0 = khóa ngay
  int clipSecs = 20;
  bool bg = true;
  bool biometricEnabled = false;
  bool biometricAvailable = false;
  NeonTheme get palette => kThemes[themeIdx];

  // ---- giao diện danh sách
  String category = 'Tất cả';
  String sort = kSorts[0];
  String query = '';

  // ---- nội bộ
  int _fails = 0;
  DateTime _blockUntil = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? _bgAt;
  Timer? _clipTimer;
  String? _clipText;
  DateTime? _clipExpiry;
  final _auth = LocalAuthentication();
  static const _secure = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
  );
  static const _kPw = 'master_pw';

  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    themeIdx = (prefs.getInt('theme') ?? 0).clamp(0, kThemes.length - 1).toInt();
    autolock = prefs.getInt('autolock') ?? 1;
    clipSecs = prefs.getInt('clip') ?? 20;
    bg = prefs.getBool('bg') ?? true;
    hasVault = await Vault.exists();
    biometricAvailable = await _bioAvailable();
    biometricEnabled = biometricAvailable && (prefs.getBool('bio') ?? false);
  }

  // ------------------------------------------------------------ thông báo
  void toast(String msg, {bool error = false}) {
    final m = messengerKey.currentState;
    if (m == null) return;
    m
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg, style: TextStyle(color: error ? Colors.white : kDark, fontWeight: FontWeight.w600)),
        backgroundColor: error ? const Color(0xFFD81B60) : palette.colors[0],
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ));
  }

  // ------------------------------------------------------------ cài đặt
  void setTheme(int i) {
    themeIdx = i;
    prefs.setInt('theme', i);
    notifyListeners();
  }

  void setAutolock(int v) {
    autolock = v;
    prefs.setInt('autolock', v);
    notifyListeners();
  }

  void setClip(int v) {
    clipSecs = v;
    prefs.setInt('clip', v);
    notifyListeners();
  }

  void setBg(bool v) {
    bg = v;
    prefs.setBool('bg', v);
    notifyListeners();
  }

  void setCategory(String c) {
    category = c;
    notifyListeners();
  }

  void setSort(String s) {
    sort = s;
    notifyListeners();
  }

  void setQuery(String q) {
    query = q;
    notifyListeners();
  }

  // ------------------------------------------------------------ mở / khóa
  Future<String?> createVault(String pw, String pw2) async {
    if (pw.length < kMinMaster) return 'Mật khẩu chủ tối thiểu $kMinMaster ký tự';
    if (pw != pw2) return 'Hai mật khẩu không khớp';
    try {
      await vault.create(pw);
    } catch (_) {
      return 'Không ghi được file két sắt';
    }
    hasVault = true;
    _resetView();
    notifyListeners();
    return null;
  }

  Future<String?> unlock(String pw) async {
    final wait = _blockUntil.difference(DateTime.now()).inSeconds;
    if (wait > 0) return 'Nhập sai quá nhiều lần, thử lại sau ${wait + 1} giây';
    try {
      await vault.unlock(pw);
    } on WrongPassword {
      _fails++;
      if (_fails >= 5) {
        _blockUntil = DateTime.now().add(Duration(seconds: min(300, 15 * (1 << min(_fails - 5, 5)))));
      }
      return 'Sai mật khẩu!';
    } on BadVaultFile {
      return 'File két sắt bị hỏng hoặc không đọc được';
    }
    _fails = 0;
    hasVault = true;
    _resetView();
    notifyListeners();
    return null;
  }

  void _resetView() {
    category = 'Tất cả';
    query = '';
  }

  void lock() {
    _wipeClip();
    vault.lock();
    navKey.currentState?.popUntil((r) => r.isFirst);
    notifyListeners();
  }

  void onPaused() {
    if (unlocked) _bgAt = DateTime.now();
  }

  void onResumed() {
    if (_clipExpiry != null && DateTime.now().isAfter(_clipExpiry!)) _wipeClip();
    if (unlocked && _bgAt != null) {
      if (DateTime.now().difference(_bgAt!).inSeconds >= autolock * 60) lock();
    }
    _bgAt = null;
  }

  // ------------------------------------------------------------ sinh trắc học
  Future<bool> _bioAvailable() async {
    try {
      return await _auth.isDeviceSupported() && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _bioAuth() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Mở khóa accountzin',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }

  Future<String?> enableBiometric(String pw) async {
    if (!await vault.checkPassword(pw)) return 'Mật khẩu chủ không đúng';
    if (!await _bioAuth()) return 'Xác thực Face ID / Touch ID không thành công';
    await _secure.write(key: _kPw, value: pw);
    biometricEnabled = true;
    prefs.setBool('bio', true);
    notifyListeners();
    return null;
  }

  Future<void> disableBiometric() async {
    try {
      await _secure.delete(key: _kPw);
    } catch (_) {}
    biometricEnabled = false;
    prefs.setBool('bio', false);
    notifyListeners();
  }

  /// Trả về thông báo lỗi; null nếu thành công hoặc người dùng tự hủy.
  Future<String?> unlockBiometric() async {
    if (!biometricEnabled || !await _bioAuth()) return null;
    final pw = await _secure.read(key: _kPw);
    if (pw == null) {
      await disableBiometric();
      return 'Chưa lưu mật khẩu, hãy nhập tay rồi bật lại Face ID';
    }
    final err = await unlock(pw);
    if (err == 'Sai mật khẩu!') {
      await disableBiometric();
      return 'Mật khẩu đã đổi, hãy nhập tay rồi bật lại Face ID';
    }
    return err;
  }

  Future<String?> changeMaster(String old, String n, String n2) async {
    if (!await vault.checkPassword(old)) return 'Mật khẩu hiện tại không đúng';
    if (n.length < kMinMaster) return 'Mật khẩu mới tối thiểu $kMinMaster ký tự';
    if (n != n2) return 'Hai mật khẩu mới không khớp';
    try {
      await vault.changeMaster(n);
    } catch (_) {
      return 'Không ghi được file két sắt';
    }
    if (biometricEnabled) await _secure.write(key: _kPw, value: n);
    return null;
  }

  // ------------------------------------------------------------ clipboard
  Future<void> copy(String text, String msg, {bool wipe = false}) async {
    if (text.isEmpty) {
      toast('Không có nội dung để sao chép');
      return;
    }
    await Clipboard.setData(ClipboardData(text: text));
    _clipTimer?.cancel();
    var m = msg;
    if (wipe && clipSecs > 0) {
      _clipText = text;
      _clipExpiry = DateTime.now().add(Duration(seconds: clipSecs));
      _clipTimer = Timer(Duration(seconds: clipSecs), _wipeClip);
      m += ' (tự xóa sau ${clipSecs}s)';
    }
    toast(m);
  }

  Future<void> _wipeClip() async {
    _clipTimer?.cancel();
    final t = _clipText;
    _clipText = null;
    _clipExpiry = null;
    if (t == null) return;
    try {
      final c = await Clipboard.getData(Clipboard.kTextPlain);
      if (c?.text == t) await Clipboard.setData(const ClipboardData(text: ''));
    } catch (_) {}
  }

  // ------------------------------------------------------------ dữ liệu
  int get total => vault.items.length;

  Map<String, int> get _pwCount {
    final m = <String, int>{};
    for (final i in vault.items) {
      m[i.pwd] = (m[i.pwd] ?? 0) + 1;
    }
    return m;
  }

  bool isDup(Item it) => (_pwCount[it.pwd] ?? 0) > 1;
  int get strongCount => vault.items.where((i) => strengthOf(i.pwd).score >= 4).length;
  int get weakCount => vault.items.where((i) => strengthOf(i.pwd).score <= 2).length;
  int get dupCount {
    final m = _pwCount;
    return vault.items.where((i) => (m[i.pwd] ?? 0) > 1).length;
  }

  int countFor(String c) {
    if (c == 'Tất cả') return total;
    if (c == 'Yêu thích') return vault.items.where((i) => i.fav).length;
    return vault.items.where((i) => i.cat == c).length;
  }

  List<Item> get visibleItems {
    final q = query.toLowerCase().trim();
    bool match(Item i) {
      if (!(category == 'Tất cả' || (category == 'Yêu thích' && i.fav) || i.cat == category)) return false;
      if (q.isEmpty) return true;
      return ['service', 'user', 'note', 'url'].any((k) => i.s(k).toLowerCase().contains(q));
    }

    final list = vault.items.where(match).toList();
    switch (sort) {
      case 'Cũ nhất':
        list.sort((a, b) => a.updated.compareTo(b.updated));
      case 'A → Z':
        list.sort((a, b) => a.service.toLowerCase().compareTo(b.service.toLowerCase()));
      case 'Z → A':
        list.sort((a, b) => b.service.toLowerCase().compareTo(a.service.toLowerCase()));
      case 'Yếu nhất trước':
        list.sort((a, b) => strengthOf(a.pwd).score.compareTo(strengthOf(b.pwd).score));
      default:
        list.sort((a, b) => b.updated.compareTo(a.updated));
    }
    return [...list.where((i) => i.fav), ...list.where((i) => !i.fav)];
  }

  Future<bool> _persist() async {
    try {
      await vault.save();
      return true;
    } catch (_) {
      toast('Lỗi: không ghi được file két sắt!', error: true);
      return false;
    }
  }

  Future<void> saveItem(Item data) async {
    final idx = vault.items.indexWhere((i) => i.id == data['id']);
    if (idx >= 0) {
      vault.items[idx] = data;
    } else {
      vault.items.add(data);
    }
    if (await _persist()) {
      notifyListeners();
      toast('Đã lưu tài khoản');
    }
  }

  Future<void> toggleFav(Item it) async {
    it['fav'] = !it.fav;
    if (await _persist()) {
      notifyListeners();
      toast(it.fav ? 'Đã thêm vào Yêu thích ⭐' : 'Đã bỏ khỏi Yêu thích');
    }
  }

  Future<void> deleteItem(Item it) async {
    vault.items.removeWhere((i) => i.id == it.id);
    if (await _persist()) {
      notifyListeners();
      toast('Đã xóa tài khoản', error: true);
    }
  }

  /// Gộp danh sách nhập từ file ngoài. Trả về số tài khoản mới thêm.
  Future<int> mergeItems(List<dynamic> raw) async {
    final exist = {for (final i in vault.items) '${i.service}|${i.user}|${i.pwd}'};
    var added = 0;
    for (final d in raw) {
      final c = cleanItem(d);
      if (c == null) continue;
      final key = '${c.service}|${c.user}|${c.pwd}';
      if (!exist.add(key)) continue;
      vault.items.add(c);
      added++;
    }
    if (await _persist()) notifyListeners();
    return added;
  }
}
