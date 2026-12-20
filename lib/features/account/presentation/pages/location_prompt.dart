import 'package:flutter/material.dart';

/// Stands in for the system location prompt.
Future<bool> askLocation(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Allow "Golden Match" to use your location?'),
        content: const Text('Your location is used to show members near you.'),
        actionsOverflowAlignment: OverflowBarAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow while using app')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow once')),
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Don't allow")),
        ],
      ),
    ) ??
    false;
