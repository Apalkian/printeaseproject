import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/cart_item.dart';
import '../../models/service_item.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/common.dart';

class UploadSpecsScreen extends StatefulWidget {
  final ServiceItem service;
  const UploadSpecsScreen({super.key, required this.service});

  @override
  State<UploadSpecsScreen> createState() => _UploadSpecsScreenState();
}

class _UploadSpecsScreenState extends State<UploadSpecsScreen> {
  final _form = GlobalKey<FormState>();
  final _copies = TextEditingController(text: '1');
  final _pages = TextEditingController(text: '1');
  final _range = TextEditingController(text: 'All');
  PlatformFile? _file;
  String? _fileError;
  String _paperSize = paperSizes[1];
  String _color = colorModes[0];
  String _sides = sidesOptions[0];
  String _paperType = paperTypes[0];

  @override
  void dispose() {
    _copies.dispose();
    _pages.dispose();
    _range.dispose();
    super.dispose();
  }

  int get _copiesN => int.tryParse(_copies.text) ?? 0;
  int get _pagesN => int.tryParse(_pages.text) ?? 0;

  double get _estimate => widget.service.priceFor(
      color: _color == 'Color', pages: _pagesN, copies: _copiesN);

  Future<void> _pickFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: AppConfig.allowedExtensions,
      withData: true,
    );
    if (res == null || res.files.isEmpty) return;
    final f = res.files.first;
    setState(() {
      if (f.size > AppConfig.maxFileBytes) {
        _file = null;
        _fileError = 'File is too large (max 10 MB).';
      } else if (!AppConfig.allowedExtensions.contains((f.extension ?? '').toLowerCase())) {
        _file = null;
        _fileError = 'Unsupported file type.';
      } else {
        _file = f;
        _fileError = null;
      }
    });
  }

  void _addToCart() {
    final needFile = widget.service.requiresFile && _file == null;
    setState(() => _fileError = needFile ? 'Please upload a file.' : _fileError);
    if (!_form.currentState!.validate() || needFile || _fileError != null) return;
    context.read<CartProvider>().add(CartItem(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          service: widget.service,
          file: _file,
          paperSize: _paperSize,
          colorMode: _color,
          sides: _sides,
          paperType: _paperType,
          pageRange: _range.text.trim().isEmpty ? 'All' : _range.text.trim(),
          pages: _pagesN,
          copies: _copiesN,
        ));
    showMsg(context, 'Added to cart');
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Widget _dropdown(String label, String value, List<String> items, ValueChanged<String> onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: (v) => setState(() => onChanged(v!)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    return Scaffold(
      appBar: AppBar(title: const Text('Upload File & Specs')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(s.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickFile,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _fileError != null ? kRed : kPrimary, width: 2),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.upload_file, size: 32, color: kPrimary),
                const SizedBox(height: 6),
                Text(
                  s.requiresFile
                      ? 'Choose file (PDF, DOCX, JPG, PNG)'
                      : 'Optional: attach a file (PDF, DOCX, JPG, PNG)',
                  style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w600),
                ),
              ]),
            ),
          ),
          if (_fileError != null)
            Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_fileError!, style: const TextStyle(color: kRed))),
          if (_file != null)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FB), borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.insert_drive_file, color: kPrimary),
                const SizedBox(width: 8),
                Expanded(child: Text(_file!.name, overflow: TextOverflow.ellipsis)),
                Text('${(_file!.size / 1024 / 1024).toStringAsFixed(2)} MB'),
                IconButton(
                    onPressed: () => setState(() => _file = null),
                    icon: const Icon(Icons.close, size: 18)),
              ]),
            ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _dropdown('Paper size', _paperSize, paperSizes, (v) => _paperSize = v)),
            const SizedBox(width: 12),
            Expanded(child: _dropdown('Color mode', _color, colorModes, (v) => _color = v)),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _dropdown('Sides', _sides, sidesOptions, (v) => _sides = v)),
            const SizedBox(width: 12),
            Expanded(child: _dropdown('Paper type', _paperType, paperTypes, (v) => _paperType = v)),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _pages,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Number of pages'),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return (n == null || n < 1) ? 'Enter 1 or more' : null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _copies,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Copies'),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return (n == null || n < 1 || n > 999) ? 'Enter 1 to 999' : null;
                },
              ),
            ),
          ]),
          const SizedBox(height: 14),
          TextFormField(
            controller: _range,
            decoration: const InputDecoration(
                labelText: 'Page range', hintText: 'All, or e.g. 1-5, 8'),
            validator: (v) => (v != null && !RegExp(r'^[0-9,\-\s]*$|^[Aa]ll$').hasMatch(v))
                ? 'Use All or numbers like 1-5, 8'
                : null,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: const Color(0xFFE8F0FB), borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Estimated total'),
              Text(peso(_estimate),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold, color: kGreen)),
            ]),
          ),
          const SizedBox(height: 20),
          PrimaryButton(label: 'Add to Cart', onPressed: _addToCart),
        ]),
      ),
    );
  }
}