import 'dart:typed_data';

/// Satu foto yang diunggah bersama listing. Domain hanya perlu nama berkas
/// dan cara membaca isinya; dari mana foto itu berasal (galeri, kamera)
/// adalah urusan lapisan presentation.
class ListingPhoto {
  const ListingPhoto({required this.name, required this.readBytes});

  final String name;
  final Future<Uint8List> Function() readBytes;
}
