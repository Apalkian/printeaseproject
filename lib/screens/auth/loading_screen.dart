import 'package:flutter/material.dart';

import '../../core/theme.dart';

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPrimary,
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const Text('PE',
                style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: kPrimary)),
          ),
          const SizedBox(height: 20),
          const Text('PrintEase',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 8),
          const Text('Print smarter. Pick up faster.',
              style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 32),
          const CircularProgressIndicator(color: Colors.white),
        ]),
      ),
    );
  }
}
