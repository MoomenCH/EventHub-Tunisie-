import 'package:flutter/material.dart';

/// Shown to a guest who tries to book. Pops `true` when they want to sign in.
class AccountPrompt extends StatelessWidget {
  const AccountPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Connectez-vous pour réserver'),
      content: const Text(
        'Vos billets sont rattachés à votre compte. Votre panier est conservé '
        'pendant la connexion.',
        style: TextStyle(fontSize: 13, height: 1.45),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Plus tard'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Se connecter'),
        ),
      ],
    );
  }
}
