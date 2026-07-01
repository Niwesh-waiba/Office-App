import 'package:flutter/material.dart';

/// Avatar that shows the user's photo, or a colourful initials fallback keyed
/// off their name (so each person gets a stable, distinct colour).
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 22,
  });

  final String name;
  final String? photoUrl;
  final double radius;

  // Tints drawn from the Aurora accent system so initials stay on-brand.
  static const _palette = [
    Color(0xFF2FE6C6), // teal
    Color(0xFF5BC8E0), // cyan
    Color(0xFF46D98A), // green
    Color(0xFFE0B36A), // gold
    Color(0xFFD9C18B), // gold soft
    Color(0xFF0FA98E), // teal dark
    Color(0xFF7BD389), // light green
    Color(0xFF6FD0C0), // aqua
  ];

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  Color get _color {
    if (name.isEmpty) return _palette.first;
    final hash = name.codeUnits.fold<int>(0, (a, b) => a + b);
    return _palette[hash % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return CircleAvatar(radius: radius, backgroundImage: NetworkImage(photoUrl!));
    }
    final color = _color;
    return CircleAvatar(
      radius: radius,
      backgroundColor: color.withValues(alpha: 0.15),
      child: Text(
        _initials,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.8,
        ),
      ),
    );
  }
}
