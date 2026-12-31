import 'package:flutter/material.dart';

/// Shown to a guest whose action needs an account. Pops `true` when they want to sign in.
class AccountPrompt extends StatelessWidget {
  const AccountPrompt({
    super.key,
    this.title = 'Connectez-vous pour réserver',
    this.message =
        'Vos billets sont rattachés à votre compte. Votre panier est conservé '
        'pendant la connexion.',
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(
        message,
        style: const TextStyle(fontSize: 13, height: 1.45),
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
