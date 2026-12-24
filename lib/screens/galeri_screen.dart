import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../utils/urut_foto.dart';
import '../widgets/dialog_ubah_judul.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final Set<String> _terpilih = {};
  final TextEditingController _pencarian = TextEditingController();
  Urutan _urutan = Urutan.terbaru;

  bool get _modeSeleksi => _terpilih.isNotEmpty;

  @override
  void dispose() {
    _pencarian.dispose();
    super.dispose();
  }

  void _alihPilihan(String id) {
    setState(() {
      if (!_terpilih.remove(id)) _terpilih.add(id);
    });
  }

  void _batalSeleksi() => setState(_terpilih.clear);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();

    return PopScope(
      canPop: !_modeSeleksi,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _batalSeleksi();
      },
      child: Scaffold(
        appBar: _modeSeleksi ? _appBarSeleksi(provider) : _appBarBiasa(),
        body: provider.kosong ? const EmptyState() : _isiGaleri(provider),
        floatingActionButton: _modeSeleksi
            ? null
            : FloatingActionButton(
                onPressed: provider.sedangMemuat
                    ? null
                    : _tampilkanPilihanSumber,
                tooltip: 'Tambah foto',
                child: provider.sedangMemuat
                    ? const CircularProgressIndicator()
                    : const Icon(Icons.add_a_photo),
              ),
      ),
    );
  }

  Widget _isiGaleri(DokumentasiProvider provider) {
    final daftar = saringDanUrutkan(
      provider.daftarFoto,
      _pencarian.text,
      _urutan,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            controller: _pencarian,
            onChanged: (_) => setState(_terpilih.clear),
            decoration: InputDecoration(
              hintText: 'Cari judul foto',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _pencarian.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(_pencarian.clear),
                    ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: daftar.isEmpty
              ? const Center(child: Text('Foto tidak ditemukan'))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: daftar.length,
                  itemBuilder: (context, indeks) =>
                      _itemGaleri(provider, daftar[indeks]),
                ),
        ),
      ],
    );
  }

  AppBar _appBarBiasa() {
    return AppBar(
      title: const Text('Dokumentasi Lapangan'),
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      actions: [
        PopupMenuButton<Urutan>(
          icon: const Icon(Icons.sort),
          tooltip: 'Urutkan',
          initialValue: _urutan,
          onSelected: (pilihan) => setState(() => _urutan = pilihan),
          itemBuilder: (_) => [
            for (final u in Urutan.values)
              PopupMenuItem(value: u, child: Text(u.label)),
          ],
        ),
      ],
    );
  }

  AppBar _appBarSeleksi(DokumentasiProvider provider) {
    return AppBar(
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: _batalSeleksi,
      ),
      title: Text('${_terpilih.length} terpilih'),
      actions: [
        IconButton(
          icon: const Icon(Icons.delete),
          tooltip: 'Hapus terpilih',
          onPressed: () => _hapusTerpilih(provider),
        ),
        if (_terpilih.length == 1)
          PopupMenuButton<String>(
            onSelected: (pilihan) {
              final foto = provider.daftarFoto.firstWhere(
                (f) => f.id == _terpilih.first,
              );
              _batalSeleksi();
              if (pilihan == 'detail') {
                _bukaDetail(foto);
              } else {
                _ubahJudul(provider, foto);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'detail', child: Text('Lihat Detail')),
              PopupMenuItem(value: 'judul', child: Text('Ubah Judul')),
            ],
          ),
      ],
    );
  }

  Widget _itemGaleri(DokumentasiProvider provider, FotoDokumentasi foto) {
    return Dismissible(
      key: ValueKey(foto.id),
      direction: _modeSeleksi
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasi('Hapus foto "${foto.judul}"?'),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Foto "${foto.judul}" dihapus')));
      },
      child: FotoCard(
        foto: foto,
        terpilih: _terpilih.contains(foto.id),
        onTap: () => _modeSeleksi ? _alihPilihan(foto.id) : _bukaDetail(foto),
        onLongPress: () => _alihPilihan(foto.id),
      ),
    );
  }

  Future<void> _hapusTerpilih(DokumentasiProvider provider) async {
    final yakin = await _konfirmasi('Hapus ${_terpilih.length} foto terpilih?');
    if (!yakin || !mounted) return;
    provider.hapusBanyak(Set.of(_terpilih));
    _batalSeleksi();
  }

  void _bukaDetail(FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  Future<void> _ubahJudul(
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) async {
    final judulBaru = await showDialog<String>(
      context: context,
      builder: (_) => DialogUbahJudul(judulAwal: foto.judul),
    );
    if (judulBaru != null) provider.ubahJudul(foto.id, judulBaru);
  }

  Future<bool> _konfirmasi(String pesan) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text(pesan),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  void _tampilkanPilihanSumber() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Pratinjau Kamera Langsung'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(dariKamera: false);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto({required bool dariKamera}) async {
    final status = dariKamera ? await mintaIzinKamera() : StatusIzin.diizinkan;
    if (!mounted) return;

    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan();
      return;
    }

    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan() async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }
}
