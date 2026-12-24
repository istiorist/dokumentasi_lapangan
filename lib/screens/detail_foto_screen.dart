import 'dart:io';

import 'package:flutter/material.dart';

import '../models/foto_dokumentasi.dart';

/// Layar detail satu foto dokumentasi.
class DetailFotoScreen extends StatefulWidget {
  const DetailFotoScreen({
    super.key,
    required this.foto,
    required this.pathFoto,
  });

  final FotoDokumentasi foto;
  final String pathFoto;

  @override
  State<DetailFotoScreen> createState() => _DetailFotoScreenState();
}

class _DetailFotoScreenState extends State<DetailFotoScreen> {
  final TransformationController _controller = TransformationController();
  bool _sudahDiperbesar = false;
  bool _tampilkanOverlay = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _alihZoom() {
    setState(() {
      _sudahDiperbesar = !_sudahDiperbesar;
      _controller.value = _sudahDiperbesar
          ? Matrix4.diagonal3Values(2.5, 2.5, 1)
          : Matrix4.identity();
    });
  }

  void _alihOverlay() {
    setState(() => _tampilkanOverlay = !_tampilkanOverlay);
  }

  String _formatWaktu(DateTime waktu) {
    String dua(int nilai) => nilai.toString().padLeft(2, '0');
    return '${dua(waktu.day)}-${dua(waktu.month)}-${waktu.year} '
        '${dua(waktu.hour)}:${dua(waktu.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final foto = widget.foto;

    return Scaffold(
      appBar: AppBar(
        title: Text(foto.judul),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(
              _tampilkanOverlay ? Icons.visibility_off : Icons.visibility,
            ),
            tooltip: _tampilkanOverlay
                ? 'Sembunyikan keterangan'
                : 'Tampilkan keterangan',
            onPressed: _alihOverlay,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    onDoubleTap: _alihZoom,
                    child: InteractiveViewer(
                      transformationController: _controller,
                      minScale: 1,
                      maxScale: 4,
                      child: Image.file(
                        File(widget.pathFoto),
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Icon(Icons.broken_image, size: 64),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                if (_tampilkanOverlay)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: IgnorePointer(child: _overlay(foto)),
                  ),
              ],
            ),
          ),
          const SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Cubit (pinch) atau ketuk dua kali untuk memperbesar foto.',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Latar semi-transparan agar teks terbaca di foto terang maupun gelap.
  Widget _overlay(FotoDokumentasi foto) {
    return Container(
      color: Colors.black54,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            foto.judul,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Diambil pada ${_formatWaktu(foto.waktuAmbil)}',
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
