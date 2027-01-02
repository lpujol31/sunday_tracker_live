import 'package:flutter/material.dart';

/// Adresses publiques des photos d'un point (point de passage, départ, arrivée).
/// Format mobile : `{'photos': [{'local': <chemin téléphone>, 'url': <http>}]}`.
/// Une photo sans `url` n'a pas encore quitté le téléphone : rien à afficher.
List<String> photoUrlsOf(Object? point) {
  final photos = point is Map ? point['photos'] : null;
  if (photos is! List) return const [];
  return [
    for (final p in photos)
      if (p is Map)
        if (p['url'] case final String url when url.isNotEmpty) url,
  ];
}

/// Bande de vignettes défilante ; [onOpen] reçoit le rang de la photo touchée.
class PhotoStrip extends StatelessWidget {
  final List<String> urls;
  final double size;
  final ValueChanged<int> onOpen;
  const PhotoStrip({super.key, required this.urls, required this.size, required this.onOpen});

  Widget _tile(Widget child) => Container(
    width: size, height: size,
    color: const Color(0xFF2A2A2A),
    alignment: Alignment.center,
    child: child,
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    height: size,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: urls.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) => GestureDetector(
        onTap: () => onOpen(i),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size / 9),
          child: Image.network(
            urls[i], height: size, width: size, fit: BoxFit.cover,
            loadingBuilder: (_, child, progress) => progress == null
                ? child
                : _tile(const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white38))),
            errorBuilder: (_, _, _) =>
                _tile(const Icon(Icons.broken_image, color: Colors.white24, size: 22)),
          ),
        ),
      ),
    ),
  );
}
