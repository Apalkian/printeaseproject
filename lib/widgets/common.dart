import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/theme.dart';

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Color color;
  final bool outlined;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.color = kPrimary,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: outlined ? color : Colors.white))
        : Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold));
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: outlined
          ? OutlinedButton(
              onPressed: loading ? null : onPressed,
              style: OutlinedButton.styleFrom(
                  foregroundColor: color, side: BorderSide(color: color), shape: shape),
              child: child)
          : FilledButton(
              onPressed: loading ? null : onPressed,
              style: FilledButton.styleFrom(backgroundColor: color, shape: shape),
              child: child),
    );
  }
}

Color statusColor(String status) {
  switch (status) {
    case OrderStatus.awaitingPayment:
      return kRed;
    case OrderStatus.pendingVerification:
      return kOrange;
    case OrderStatus.paid:
    case OrderStatus.readyForPickup:
    case OrderStatus.completed:
      return kGreen;
    case OrderStatus.cancelled:
      return Colors.grey;
    default:
      return kPrimary; // queued, printing
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: statusColor(status), borderRadius: BorderRadius.circular(14)),
      child: Text(status,
          style: const TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

class InfoBanner extends StatelessWidget {
  final String text;
  final Color color;
  final IconData icon;
  const InfoBanner(this.text,
      {super.key, this.color = kOrange, this.icon = Icons.info_outline});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: color.withValues(alpha: 0.95)))),
      ]),
    );
  }
}

void showMsg(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg), backgroundColor: error ? kRed : null));
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  const EmptyState(
      {super.key, required this.icon, required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(
              radius: 60,
              backgroundColor: Colors.grey.shade200,
              child: Icon(icon, size: 56, color: Colors.grey)),
          const SizedBox(height: 20),
          Text(title,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: kPrimary)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, textAlign: TextAlign.center),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ]),
      ),
    );
  }
}
