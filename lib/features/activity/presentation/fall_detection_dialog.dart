import 'dart:async';
import 'package:flutter/material.dart';

class FallDetectionDialog extends StatefulWidget {
  final VoidCallback onConfirmed;

  const FallDetectionDialog({super.key, required this.onConfirmed});

  @override
  State<FallDetectionDialog> createState() => _FallDetectionDialogState();
}

class _FallDetectionDialogState extends State<FallDetectionDialog> {
  bool _showSecondaryMessage = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 15), () {
      if (mounted) {
        setState(() {
          _showSecondaryMessage = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 32),
            SizedBox(width: 12),
            Text('¿Estás bien?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Hemos detectado una posible caída.\n¿Puedes confirmar que estás bien?',
              style: TextStyle(fontSize: 16),
            ),
            if (_showSecondaryMessage) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Por favor responde. Si no respondes, notificaremos a tus contactos de emergencia.',
                        style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => widget.onConfirmed(),
            child: const Text('Estoy bien', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
