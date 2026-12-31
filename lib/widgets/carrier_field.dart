import 'package:flutter/material.dart';

import '../services/seed_data.dart';
import 'common.dart';

/// Mobile operator selector required by the Konnect and GDA payments, shared
/// by the single booking and the cart forms.
class CarrierField extends StatelessWidget {
  const CarrierField({super.key, required this.value, required this.onChanged});

  /// Empty until the member picks an operator.
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel(label: 'Opérateur mobile', required: true),
        DropdownButtonFormField<String>(
          key: const ValueKey('mobile-carrier'),
          initialValue: value.isEmpty ? null : value,
          isExpanded: true,
          hint: const Text('Choisir un opérateur'),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.cell_tower_rounded, size: 19),
          ),
          items: [
            for (final carrier in kMobileCarriers)
              DropdownMenuItem(value: carrier, child: Text(carrier)),
          ],
          validator: (v) =>
              (v == null || v.isEmpty) ? 'Opérateur mobile requis' : null,
          onChanged: (v) => onChanged(v ?? ''),
        ),
      ],
    );
  }
}
