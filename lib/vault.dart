import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path_provider/path_provider.dart';

/// Định dạng file két GIỐNG HỆT bản PC (Python):
///   {"salt": base64(16 byte), "data": <token Fernet>}
///   key = PBKDF2-HMAC-SHA256(mật khẩu chủ, salt, 480.000 vòng, 32 byte)
///   Fernet = 0x80 | timestamp(8) | IV(16) | AES-128-CBC(PKCS7) | HMAC-SHA256(32)
///   (16 byte đầu của key để ký HMAC, 16 byte sau để mã hóa AES)

class WrongPassword implements Exception {}

class BadVaultFile implements Exception {}

class VaultData {
  final Uint8List salt;
  final Uint8List key;
  final List<Map<String, dynamic>> items;
  VaultData(this.salt, this.key, this.items);
}

Uint8List _randomBytes(int n) {
  final r = Random.secure();
  return Uint8List.fromList(List<int>.generate(n, (_) => r.nextInt(256)));
}

bool _constEq(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

class Vault {
  static const vaultName = 'ket_sat_v3.dat';
  static final _aes = AesCbc.with128bits(macAlgorithm: MacAlgorithm.empty);
  static final _hmac = Hmac.sha256();

  Uint8List? _key;
  Uint8List? _salt;
  List<Map<String, dynamic>> items = [];

  bool get unlocked => _key != null;

  // ------------------------------------------------------------ file
  static Future<File> _file([String suffix = '']) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$vaultName$suffix');
  }

  static Future<bool> exists() async => (await _file()).exists();

  // ------------------------------------------------------------ mã hóa
  static Future<Uint8List> deriveKey(String password, Uint8List salt) async {
    final kdf = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 480000, bits: 256);
    final k = await kdf.deriveKeyFromPassword(password: password, nonce: salt);
    return Uint8List.fromList(await k.extractBytes());
  }

  static Future<String> _fernetEncrypt(Uint8List key, List<int> plain) async {
    final iv = _randomBytes(16);
    final box = await _aes.encrypt(plain, secretKey: SecretKey(key.sublist(16)), nonce: iv);
    final ts = ByteData(8)..setUint64(0, DateTime.now().millisecondsSinceEpoch ~/ 1000, Endian.big);
    final body = BytesBuilder()
      ..addByte(0x80)
      ..add(ts.buffer.asUint8List())
      ..add(iv)
      ..add(box.cipherText);
    final bodyBytes = body.toBytes();
    final mac = await _hmac.calculateMac(bodyBytes, secretKey: SecretKey(key.sublist(0, 16)));
    return base64Url.encode([...bodyBytes, ...mac.bytes]);
  }

  static Future<List<int>> _fernetDecrypt(Uint8List key, String token) async {
    final data = base64Url.decode(token.trim());
    if (data.length < 1 + 8 + 16 + 16 + 32 || data[0] != 0x80) throw BadVaultFile();
    final body = data.sublist(0, data.length - 32);
    final given = data.sublist(data.length - 32);
    final mac = await _hmac.calculateMac(body, secretKey: SecretKey(key.sublist(0, 16)));
    if (!_constEq(mac.bytes, given)) throw WrongPassword();
    final iv = data.sublist(9, 25);
    final cipher = data.sublist(25, data.length - 32);
    return _aes.decrypt(SecretBox(cipher, nonce: iv, mac: Mac.empty), secretKey: SecretKey(key.sublist(16)));
  }

  /// Đọc + giải mã nội dung 1 file két. Ném WrongPassword nếu sai mật khẩu, BadVaultFile nếu file hỏng.
  static Future<VaultData> parse(String content, String master) async {
    try {
      final raw = jsonDecode(content) as Map<String, dynamic>;
      final salt = Uint8List.fromList(base64.decode(raw['salt'] as String));
      final key = await deriveKey(master, salt);
      final plain = await _fernetDecrypt(key, raw['data'] as String);
      final list = jsonDecode(utf8.decode(plain)) as List;
      return VaultData(salt, key, [for (final e in list) Map<String, dynamic>.from(e as Map)]);
    } on WrongPassword {
      rethrow;
    } on BadVaultFile {
      rethrow;
    } catch (_) {
      throw BadVaultFile();
    }
  }

  // ------------------------------------------------------------ thao tác
  Future<void> create(String master) async {
    _salt = _randomBytes(16);
    _key = await deriveKey(master, _salt!);
    items = [];
    await save();
  }

  /// Thử file chính, nếu file hỏng (không phải sai mật khẩu) thì thử file .bak.
  Future<void> unlock(String master) async {
    for (final suffix in ['', '.bak']) {
      final f = await _file(suffix);
      if (!await f.exists()) continue;
      try {
        final d = await parse(await f.readAsString(), master);
        _salt = d.salt;
        _key = d.key;
        items = d.items;
        return;
      } on BadVaultFile {
        continue;
      }
    }
    throw BadVaultFile();
  }

  Future<bool> checkPassword(String pw) async =>
      _constEq(await deriveKey(pw, _salt!), _key!);

  Future<void> save() async {
    final token = await _fernetEncrypt(_key!, utf8.encode(jsonEncode(items)));
    final f = await _file();
    final tmp = await _file('.tmp');
    await tmp.writeAsString(jsonEncode({'salt': base64.encode(_salt!), 'data': token}), flush: true);
    if (await f.exists()) await f.copy('${f.path}.bak');
    await tmp.rename(f.path);
  }

  Future<void> changeMaster(String newPw) async {
    _salt = _randomBytes(16);
    _key = await deriveKey(newPw, _salt!);
    await save();
  }

  /// Chép file két (vẫn mã hóa) ra thư mục tạm để chia sẻ/sao lưu.
  Future<String> backupCopy() async {
    await save();
    final tmp = await getTemporaryDirectory();
    final d = DateTime.now();
    String p(int n) => n.toString().padLeft(2, '0');
    final dst = File('${tmp.path}/ket_sat_backup_${d.year}${p(d.month)}${p(d.day)}.dat');
    await (await _file()).copy(dst.path);
    return dst.path;
  }

  void lock() {
    _key = null;
    _salt = null;
    items = [];
  }
}
