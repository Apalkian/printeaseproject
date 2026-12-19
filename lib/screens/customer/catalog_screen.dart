import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/service_item.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common.dart';
import 'service_detail_screen.dart';
import 'upload_specs_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _db = FirestoreService();
  String _query = '';
  String _chip = 'All';

  static const _chips = ['All', 'Document', 'Copy', 'Scan', 'Photo'];

  bool _matchChip(ServiceItem s) {
    final n = s.name.toLowerCase();
    switch (_chip) {
      case 'Document':
        return n.contains('document');
      case 'Copy':
        return n.contains('copy');
      case 'Scan':
        return n.contains('scan');
      case 'Photo':
        return n.contains('photo') && !n.contains('copy');
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: TextField(
          onChanged: (v) => setState(() => _query = v.toLowerCase()),
          decoration: InputDecoration(
            hintText: 'Search services',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
          ),
        ),
      ),
      Expanded(
        child: StreamBuilder<List<ServiceItem>>(
          stream: _db.servicesStream(),
          builder: (context, snap) {
            if (snap.hasError) {
              return const EmptyState(
                  icon: Icons.error_outline, title: 'Could not load services');
            }
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final all = snap.data!;
            final list = all
                .where((s) => s.name.toLowerCase().contains(_query) && _matchChip(s))
                .toList();

            return ListView(padding: const EdgeInsets.all(16), children: [
              // Banner
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: kPrimary, borderRadius: BorderRadius.circular(14)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('PRINT • COPY • SCAN',
                      style: TextStyle(
                          color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('Order your prints online',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.white, foregroundColor: kPrimary),
                    onPressed: all.isEmpty
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => UploadSpecsScreen(service: all.first))),
                    child: const Text('Order Now'),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              // Category chips
              SizedBox(
                height: 40,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final c in _chips)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                          label: Text(c),
                          selected: _chip == c,
                          onSelected: (_) => setState(() => _chip = c)),
                    ),
                ]),
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: EmptyState(
                      icon: Icons.print_disabled_outlined,
                      title: 'No services found',
                      subtitle: 'Please check back later.'),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.7),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _ServiceCard(service: list[i]),
                ),
            ]);
          },
        ),
      ),
    ]);
  }
}

class _ServiceCard extends StatelessWidget {
  final ServiceItem service;
  const _ServiceCard({required this.service});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Container(
            width: double.infinity,
            color: Colors.grey.shade200,
            child: service.imageUrl.isEmpty
                ? const Icon(Icons.print, size: 48, color: Colors.grey)
                : Image.network(service.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, e, s) =>
                        const Icon(Icons.print, size: 48, color: Colors.grey)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(service.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text('From ${peso(service.bwPrice)} / page',
                style: const TextStyle(color: kGreen, fontSize: 12)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Row(children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ServiceDetailScreen(service: service))),
                child: const Text('Details', style: TextStyle(fontSize: 11)),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => UploadSpecsScreen(service: service))),
                child: const Text('Order', style: TextStyle(fontSize: 11)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
