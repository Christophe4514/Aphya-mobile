import 'package:flutter/material.dart';

/// Indique à l'utilisateur qu'une fonctionnalité n'est pas encore branchée.
void showComingSoon(BuildContext context, String feature) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text('« $feature » sera bientôt disponible.')),
    );
}
