import 'package:flutter/material.dart';

/// Dialog untuk mengganti judul foto.
class DialogUbahJudul extends StatefulWidget {
  const DialogUbahJudul({super.key, required this.judulAwal});

  final String judulAwal;

  @override
  State<DialogUbahJudul> createState() => _DialogUbahJudulState();
}

class _DialogUbahJudulState extends State<DialogUbahJudul> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.judulAwal,
  );
  String? _pesanError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    final judul = _controller.text.trim();
    if (judul.isEmpty) {
      setState(() => _pesanError = 'Judul tidak boleh kosong');
      return;
    }
    Navigator.of(context).pop(judul);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Judul'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Judul foto',
          errorText: _pesanError,
        ),
        onSubmitted: (_) => _simpan(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(onPressed: _simpan, child: const Text('Simpan')),
      ],
    );
  }
}
