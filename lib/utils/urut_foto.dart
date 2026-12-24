import '../models/foto_dokumentasi.dart';

/// Pilihan pengurutan galeri.
enum Urutan {
  terbaru('Terbaru'),
  terlama('Terlama'),
  judulAZ('Judul A-Z'),
  judulZA('Judul Z-A');

  const Urutan(this.label);
  final String label;
}

/// Menyaring lalu mengurutkan salinan daftar foto.
/// Daftar asli di provider tidak diubah.
List<FotoDokumentasi> saringDanUrutkan(
  List<FotoDokumentasi> daftar,
  String kataKunci,
  Urutan urutan,
) {
  final kata = kataKunci.trim().toLowerCase();
  final hasil = daftar
      .where((foto) => foto.judul.toLowerCase().contains(kata))
      .toList();

  int bandingJudul(FotoDokumentasi a, FotoDokumentasi b) =>
      a.judul.toLowerCase().compareTo(b.judul.toLowerCase());

  hasil.sort(
    (a, b) => switch (urutan) {
      Urutan.terbaru => b.waktuAmbil.compareTo(a.waktuAmbil),
      Urutan.terlama => a.waktuAmbil.compareTo(b.waktuAmbil),
      Urutan.judulAZ => bandingJudul(a, b),
      Urutan.judulZA => bandingJudul(b, a),
    },
  );
  return hasil;
}
