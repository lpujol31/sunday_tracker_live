/// Tri des photos du Storage : ce qu'une purge peut effacer sans risque.
///
/// Une photo effacée à tort est souvent perdue, une photo gardée à tort ne coûte
/// que de la place : dans le doute, on garde.
library;

/// Une photo récente peut être envoyée sans que sa sortie le sache encore (app
/// fermée ou hors réseau juste après l'envoi).
const Duration kPhotoGrace = Duration(days: 30);

/// Noms des photos citées n'importe où dans [data] (lignes `rides` ou
/// `safety_sessions`), par leur adresse distante ou leur chemin sur le téléphone.
///
/// On compare le nom du fichier et non son dossier : le dossier porte l'heure de
/// départ écrite par le téléphone (« …Z »), la base la rend autrement
/// (« …+00:00 »), et une sortie peut avoir changé de compte.
Set<String> referencedPhotoNames(Object? data) {
  final names = <String>{};
  void visit(Object? value) {
    if (value is Map) {
      value.values.forEach(visit);
    } else if (value is Iterable) {
      value.forEach(visit);
    } else if (value is String && _photoFile.hasMatch(value)) {
      names.add(photoNameOf(value));
    }
  }

  visit(data);
  return names;
}

final RegExp _photoFile = RegExp(r'\.(jpe?g|png|webp|heic)(\?.*)?$', caseSensitive: false);

/// Nom du fichier, sans dossier ni paramètres d'adresse.
String photoNameOf(String path) {
  final name = path.split('?').first.split(RegExp(r'[\\/]')).last;
  try {
    return Uri.decodeComponent(name);
  } on ArgumentError {
    return name; // « % » isolé : pas une adresse encodée
  }
}

/// Vrai si aucune sortie ne cite la photo et qu'elle n'est pas récente. Une date
/// absente ou illisible vaut récente.
bool isOrphanPhoto({
  required String name,
  required String? createdAt,
  required Set<String> referenced,
  required DateTime now,
}) {
  if (referenced.contains(photoNameOf(name))) return false;
  final created = DateTime.tryParse(createdAt ?? '');
  return created != null && now.difference(created) > kPhotoGrace;
}
