import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../models/service_item.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/common.dart';

class ServicesManageScreen extends StatelessWidget {
  const ServicesManageScreen({super.key});

  Future<void> _edit(BuildContext context, [ServiceItem? s]) async {
    final result = await showDialog<ServiceItem>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ServiceDialog(service: s),
    );
    if (result != null) {
      await FirestoreService().saveService(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = FirestoreService();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: StreamBuilder<List<ServiceItem>>(
        stream: db.servicesStream(onlyActive: false),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!;
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.print_outlined,
              title: 'No services yet',
              subtitle: 'Add your first service or load the sample services.',
              action: OutlinedButton(
                  onPressed: db.seedSampleServices,
                  child: const Text('Add sample services')),
            );
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
            for (final s in list)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 52,
                      height: 52,
                      color: Colors.grey.shade200,
                      child: s.imageUrl.isEmpty
                          ? const Icon(Icons.print, color: Colors.grey)
                          : Image.network(s.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, e, st) =>
                                  const Icon(Icons.print, color: Colors.grey)),
                    ),
                  ),
                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      'B&W ${peso(s.bwPrice)} • Color ${peso(s.colorPrice)} • ${s.active ? 'Active' : 'Archived'}'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        onPressed: () => _edit(context, s),
                        icon: const Icon(Icons.edit_outlined)),
                    IconButton(
                      tooltip: s.active ? 'Archive' : 'Restore',
                      onPressed: () => db.setServiceActive(s.id, !s.active),
                      icon: Icon(
                          s.active ? Icons.archive_outlined : Icons.unarchive_outlined,
                          color: s.active ? kRed : kGreen),
                    ),
                  ]),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

/// Add / edit dialog with photo upload.
class _ServiceDialog extends StatefulWidget {
  final ServiceItem? service;
  const _ServiceDialog({this.service});

  @override
  State<_ServiceDialog> createState() => _ServiceDialogState();
}

class _ServiceDialogState extends State<_ServiceDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _desc;
  late final TextEditingController _bw;
  late final TextEditingController _color;
  late bool _requiresFile;
  late String _imageUrl;
  PlatformFile? _photo;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = widget.service;
    _name = TextEditingController(text: s?.name ?? '');
    _desc = TextEditingController(text: s?.description ?? '');
    _bw = TextEditingController(text: s == null ? '' : s.bwPrice.toString());
    _color = TextEditingController(text: s == null ? '' : s.colorPrice.toString());
    _requiresFile = s?.requiresFile ?? true;
    _imageUrl = s?.imageUrl ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _bw.dispose();
    _color.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (res == null || res.files.isEmpty) return;
    final f = res.files.first;
    if (f.size > AppConfig.maxFileBytes) {
      setState(() => _error = 'Photo is too large (max 10 MB).');
      return;
    }
    setState(() {
      _photo = f;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      var url = _imageUrl;
      if (_photo != null) {
        url = await StorageService().upload(
            'services/${DateTime.now().millisecondsSinceEpoch}_${_photo!.name}', _photo!);
      }
      if (!mounted) return;
      Navigator.pop(
        context,
        ServiceItem(
          id: widget.service?.id ?? '',
          name: _name.text.trim(),
          description: _desc.text.trim(),
          imageUrl: url,
          bwPrice: double.parse(_bw.text),
          colorPrice: double.parse(_color.text),
          requiresFile: _requiresFile,
          active: widget.service?.active ?? true,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not upload the photo: $e';
        });
      }
    }
  }

  Widget _preview() {
    Widget child;
    if (_photo?.bytes != null) {
      child = Image.memory(_photo!.bytes!, fit: BoxFit.cover);
    } else if (_imageUrl.isNotEmpty) {
      child = Image.network(_imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, e, st) => const Icon(Icons.print, size: 40, color: Colors.grey));
    } else {
      child = const Icon(Icons.add_photo_alternate_outlined, size: 40, color: Colors.grey);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 140,
        width: double.infinity,
        color: Colors.grey.shade200,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _photo != null || _imageUrl.isNotEmpty;
    return AlertDialog(
      title: Text(widget.service == null ? 'Add Service' : 'Edit Service'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _preview(),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _pickPhoto,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(hasPhoto ? 'Change photo' : 'Choose photo'),
                ),
              ),
              if (hasPhoto) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Remove photo',
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                            _photo = null;
                            _imageUrl = '';
                          }),
                  icon: const Icon(Icons.delete_outline, color: kRed),
                ),
              ],
            ]),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _desc,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _bw,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'B&W price per page (₱)'),
              validator: (v) => double.tryParse(v ?? '') == null ? 'Enter a number' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _color,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Color price per page (₱)'),
              validator: (v) => double.tryParse(v ?? '') == null ? 'Enter a number' : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Customer uploads a file'),
              value: _requiresFile,
              onChanged: _saving ? null : (v) => setState(() => _requiresFile = v),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_error!, style: const TextStyle(color: kRed, fontSize: 12)),
              ),
          ]),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Save'),
        ),
      ],
    );
  }
}