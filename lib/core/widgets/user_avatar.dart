import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Round profile photo with a white ring, for use on the gradient header.
/// Shows the first letter of the name when there is no usable photo.
class UserAvatar extends StatelessWidget {
  final String name;
  final Uint8List? bytes;
  final String? url;
  final double size;

  const UserAvatar({
    super.key,
    required this.name,
    this.bytes,
    this.url,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    final letter = name.isEmpty
        ? '?'
        : String.fromCharCode(name.runes.first).toUpperCase();
    final fallback = Center(
      child: Text(
        letter,
        style: appTs(
          role: AppTextRole.heading,
          fontSize: size * 0.4,
          color: AppColors.lightText,
        ),
      ),
    );

    Widget child = fallback;
    if (bytes != null) {
      child = Image.memory(bytes!,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => fallback);
    } else if ((url ?? '').startsWith('http')) {
      child = Image.network(url!,
          fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback);
    }

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
      ),
      child: ClipOval(child: child),
    );
  }
}