import 'package:flutter/material.dart';
import '../core/constants.dart';

class ProfileAvatarIcon extends StatelessWidget {
  final String? fotoUrl;
  final VoidCallback onTap;
  final double radius;

  const ProfileAvatarIcon({
    super.key,
    required this.fotoUrl,
    required this.onTap,
    this.radius = 16,
  });

  String? _resolveUrl() {
    final raw = fotoUrl?.trim() ?? '';
    if (raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    final cleanBase = AppConfig.baseUrl.trim().endsWith('/')
        ? AppConfig.baseUrl.trim().substring(0, AppConfig.baseUrl.trim().length - 1)
        : AppConfig.baseUrl.trim();
    final cleanPath = raw.startsWith('/') ? raw : '/$raw';
    return '$cleanBase$cleanPath';
  }

  @override
  Widget build(BuildContext context) {
    final fullUrl = _resolveUrl();

    return IconButton(
      onPressed: onTap,
      tooltip: 'Profil',
      icon: CircleAvatar(
        radius: radius,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        backgroundImage: fullUrl != null ? NetworkImage(fullUrl) : null,
        onBackgroundImageError: fullUrl != null ? (_, __) {} : null,
        child: fullUrl == null
            ? Icon(Icons.person_outline, size: radius + 4)
            : null,
      ),
    );
  }
}