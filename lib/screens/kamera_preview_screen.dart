import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Halaman pratinjau kamera belakang secara langsung.
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen>
    with WidgetsBindingObserver {
  static const _batasWaktu = Duration(seconds: 20);

  CameraController? _controller;
  String? _pesan;
  bool _menyiapkan = false;
  bool _memotret = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _siapkanKamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (state == AppLifecycleState.inactive && controller != null) {
      setState(() => _controller = null);
      controller.dispose();
    } else if (state == AppLifecycleState.resumed &&
        controller == null &&
        _pesan == null) {
      _siapkanKamera();
    }
  }

  Future<void> _siapkanKamera() async {
    if (_menyiapkan) return;
    _menyiapkan = true;
    setState(() => _pesan = null);
    CameraController? baru;

    try {
      final status = await mintaIzinKamera();
      if (!mounted) return;
      if (status != StatusIzin.diizinkan) {
        setState(
          () => _pesan = status == StatusIzin.ditolakPermanen
              ? 'Izin kamera ditolak permanen. Aktifkan lewat Pengaturan.'
              : 'Izin kamera ditolak. Izinkan untuk melihat pratinjau.',
        );
        return;
      }

      final daftarKamera = await availableCameras().timeout(_batasWaktu);
      if (!mounted) return;
      if (daftarKamera.isEmpty) {
        setState(() => _pesan = 'Kamera tidak tersedia di perangkat ini.');
        return;
      }

      final belakang = daftarKamera.firstWhere(
        (k) => k.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );
      baru = CameraController(
        belakang,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await baru.initialize().timeout(_batasWaktu);
      if (!mounted) return;
      setState(() => _controller = baru);
    } catch (e) {
      if (mounted) setState(() => _pesan = 'Kamera gagal dibuka: $e');
    } finally {
      _menyiapkan = false;
      // Lepaskan kamera yang tidak jadi dipakai.
      if (baru != null && baru != _controller) {
        baru.dispose().ignore();
      }
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || _memotret) return;
    setState(() => _memotret = true);

    try {
      final hasil = await controller.takePicture();
      if (!mounted) return;
      context.read<DokumentasiProvider>().tambahFoto(
        FotoDokumentasi.dariPath(hasil.path),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $e')));
      setState(() => _memotret = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pratinjau Kamera'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: _pesan != null
            ? _tampilanPesan()
            : controller == null
            ? const CircularProgressIndicator()
            : CameraPreview(controller),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: controller == null
          ? null
          : FloatingActionButton(
              onPressed: _memotret ? null : _ambilFoto,
              tooltip: 'Ambil foto',
              child: const Icon(Icons.camera),
            ),
    );
  }

  Widget _tampilanPesan() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.no_photography, size: 64),
          const SizedBox(height: 16),
          Text(_pesan!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _siapkanKamera,
            child: const Text('Coba Lagi'),
          ),
          const TextButton(
            onPressed: bukaPengaturanAplikasi,
            child: Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }
}
