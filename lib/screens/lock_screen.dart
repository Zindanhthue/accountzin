import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class LockScreen extends StatefulWidget {
  final AppState state;
  const LockScreen({super.key, required this.state});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  bool _show = false;
  bool _busy = false;
  String? _err;

  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (s.hasVault && s.biometricEnabled) _bio();
    });
  }

  @override
  void dispose() {
    _pw.dispose();
    _pw2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _err = null;
    });
    final err = s.hasVault ? await s.unlock(_pw.text) : await s.createVault(_pw.text, _pw2.text);
    if (!mounted) return; // mở khóa thành công -> màn hình này đã bị thay
    setState(() {
      _busy = false;
      _err = err;
    });
    if (err != null && s.hasVault) _pw.clear();
  }

  Future<void> _bio() async {
    if (_busy) return;
    setState(() => _busy = true);
    final err = await s.unlockBiometric();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _err = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = s.palette.colors;
    final setup = !s.hasVault;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: NeonBackground(show: s.bg, dim: 0.5, alignment: const Alignment(0.55, 0))),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: GlassPanel(
                    border: p[1],
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🔐', style: TextStyle(fontSize: 56)),
                          const SizedBox(height: 6),
                          GradientText('ACCOUNTZIN', colors: p),
                          const SizedBox(height: 4),
                          Text(
                            setup ? 'Tạo mật khẩu chủ cho két mới' : 'Nhập mật khẩu chủ để mở két',
                            style: kMutedStyle.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 22),
                          TextField(
                            controller: _pw,
                            obscureText: !_show,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) => setup ? null : _submit(),
                            textInputAction: setup ? TextInputAction.next : TextInputAction.go,
                            decoration: InputDecoration(
                              hintText: 'Mật khẩu chủ',
                              prefixIcon: const Icon(Icons.key_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(_show ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                                onPressed: () => setState(() => _show = !_show),
                              ),
                            ),
                          ),
                          if (setup) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: _pw2,
                              obscureText: !_show,
                              onSubmitted: (_) => _submit(),
                              decoration: const InputDecoration(
                                hintText: 'Nhập lại mật khẩu',
                                prefixIcon: Icon(Icons.key_rounded),
                              ),
                            ),
                            const SizedBox(height: 12),
                            StrengthBar(password: _pw.text),
                            const SizedBox(height: 8),
                            const Text(
                              'Tối thiểu $kMinMaster ký tự. Quên mật khẩu này sẽ KHÔNG khôi phục được.',
                              textAlign: TextAlign.center,
                              style: kMutedStyle,
                            ),
                          ],
                          if (_err != null) ...[
                            const SizedBox(height: 12),
                            Text(_err!, textAlign: TextAlign.center, style: const TextStyle(color: kRed)),
                          ],
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: FilledButton(
                              onPressed: _busy ? null : _submit,
                              style: FilledButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: _busy
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2.4, color: kDark),
                                    )
                                  : Text(
                                      setup ? 'TẠO KÉT' : 'MỞ KHÓA',
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                    ),
                            ),
                          ),
                          if (!setup && s.biometricEnabled) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: _busy ? null : _bio,
                                icon: const Icon(Icons.face_rounded),
                                label: const Text('Mở bằng Face ID'),
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
