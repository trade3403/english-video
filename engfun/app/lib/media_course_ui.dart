import 'package:flutter/material.dart';

class MediaCourseBanner extends StatelessWidget {
  const MediaCourseBanner({super.key, required this.title, required this.subtitle, required this.icon});
  final String title, subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xff23366f), Color(0xff5268ad)]),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: Colors.white, size: 32),
      const SizedBox(height: 10),
      Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text(subtitle, style: const TextStyle(color: Colors.white)),
    ]),
  );
}

class MediaCourseTile extends StatelessWidget {
  const MediaCourseTile({super.key, required this.title, required this.translation, required this.metadata, required this.icon, required this.onTap});
  final String title, translation, metadata;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
          Container(width: 56, height: 64, decoration: BoxDecoration(
            color: colors.primaryContainer, borderRadius: BorderRadius.circular(14),
          ), child: Icon(icon, color: colors.onPrimaryContainer, size: 30)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(translation),
            const SizedBox(height: 6),
            Text(metadata, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          ])),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right),
        ])),
      ),
    ));
  }
}
