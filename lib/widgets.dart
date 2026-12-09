import 'dart:ui';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Hình nền phủ kín, làm tối để chữ dễ đọc. Tắt hình nền thì chỉ còn màu nền.
class NeonBackground extends StatelessWidget {
  final bool show;
  final double dim;
  final Alignment alignment;
  const NeonBackground({
    super.key,
    required this.show,
    this.dim = 0.6,
    this.alignment = const Alignment(0.6, 0),
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (show)
          Image.asset(
            'assets/background.jpg',
            fit: BoxFit.cover,
            alignment: alignment,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        Container(color: show ? kBg.withAlpha((dim * 255).round()) : kBg),
      ],
    );
  }
}

/// Khung kính mờ viền neon.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final Color border;
  final double radius;
  const GlassPanel({super.key, required this.child, required this.border, this.radius = 26});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: kPanel.withAlpha(215),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: border.withAlpha(170), width: 1.5),
          ),
          child: child,
        ),
      ),
    );
  }
}

class GradientText extends StatelessWidget {
  final String text;
  final List<Color> colors;
  final double size;
  const GradientText(this.text, {super.key, required this.colors, this.size = 28});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (r) => LinearGradient(colors: colors).createShader(r),
      child: Text(text, style: TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w800)),
    );
  }
}

class StrengthBar extends StatelessWidget {
  final String password;
  const StrengthBar({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final st = strengthOf(password);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: st.score / 5,
            minHeight: 8,
            backgroundColor: kCard,
            color: st.color,
          ),
        ),
        if (password.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Độ mạnh: ${st.label}', style: kMutedStyle),
          ),
      ],
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withAlpha(38), borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class Avatar extends StatelessWidget {
  final String service;
  final double size;
  const Avatar(this.service, {super.key, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: avatarColor(service), shape: BoxShape.circle),
      child: Text(initialOf(service),
          style: TextStyle(color: Colors.white, fontSize: size * 0.42, fontWeight: FontWeight.w800)),
    );
  }
}

/// Hộp thoại hỏi 1 mật khẩu (dùng khi bật Face ID, nhập file sao lưu...).
Future<String?> askPassword(BuildContext context, String title, String label) {
  return showDialog<String>(context: context, builder: (_) => _AskPassDialog(title: title, label: label));
}

class _AskPassDialog extends StatefulWidget {
  final String title;
  final String label;
  const _AskPassDialog({required this.title, required this.label});

  @override
  State<_AskPassDialog> createState() => _AskPassDialogState();
}

class _AskPassDialogState extends State<_AskPassDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: kPanel,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.label, style: kMutedStyle),
          const SizedBox(height: 12),
          TextField(
            controller: _c,
            obscureText: true,
            autofocus: true,
            onSubmitted: (_) => Navigator.pop(context, _c.text),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.key_rounded)),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(onPressed: () => Navigator.pop(context, _c.text), child: const Text('Xác nhận')),
      ],
    );
  }
}
