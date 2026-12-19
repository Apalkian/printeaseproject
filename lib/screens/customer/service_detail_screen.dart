import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/service_item.dart';
import '../../widgets/common.dart';
import 'upload_specs_screen.dart';

class ServiceDetailScreen extends StatelessWidget {
  final ServiceItem service;
  const ServiceDetailScreen({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(service.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 180,
            color: Colors.grey.shade200,
            child: service.imageUrl.isEmpty
                ? const Icon(Icons.print, size: 64, color: Colors.grey)
                : Image.network(service.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.print, size: 64, color: Colors.grey)),
          ),
        ),
        const SizedBox(height: 16),
        Text(service.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(service.description),
        const SizedBox(height: 16),
        Text('Black & White: ${peso(service.bwPrice)} per page',
            style: const TextStyle(color: kGreen, fontWeight: FontWeight.w600)),
        Text('Color: ${peso(service.colorPrice)} per page',
            style: const TextStyle(color: kGreen, fontWeight: FontWeight.w600)),
        const SizedBox(height: 20),
        const Text('Available options',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final o in [...paperSizes.take(3), ...colorModes, ...sidesOptions])
            Chip(label: Text(o)),
        ]),
        const SizedBox(height: 16),
        InfoBanner(
          service.requiresFile
              ? 'Upload your file in the next step. Orders are picked up at the shop. No delivery.'
              : 'Bring your paper original to the shop. Orders are picked up at the shop. No delivery.',
          icon: Icons.storefront_outlined,
          color: kPrimary,
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Start Order',
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => UploadSpecsScreen(service: service))),
        ),
      ]),
    );
  }
}
