import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

class BasicFirebasePage extends StatelessWidget {
  const BasicFirebasePage({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isFirebaseReady = Firebase.apps.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('GPS Speedometer - Firebase Setup'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            isFirebaseReady
                ? 'Firebase Connected Successfully!\nProject: ${Firebase.app().options.projectId}'
                : 'Firebase Not Initialized',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18),
          ),
        ),
      ),
    );
  }
}