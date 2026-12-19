import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_badge.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/atoms/app_text_field.dart';
import 'package:trackbatch/shared/widgets/composites/carrier_dropdown.dart';

class TypedNumberBar extends StatefulWidget {
  const TypedNumberBar({super.key, required this.onSubmit});

  final Future<String?> Function(String text, Carrier carrier) onSubmit;

  @override
  State<TypedNumberBar> createState() => _TypedNumberBarState();
}

class _TypedNumberBarState extends State<TypedNumberBar> {
  final _controller = TextEditingController();
  var _carrier = Carrier.other;
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    final error = await widget.onSubmit(_controller.text, _carrier);
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      _error = error;
      if (error == null) {
        _controller.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final desktop = AppBreakpoints.isDesktop(context);
    final field = Semantics(
      label: l10n.typedNumberTitle,
      child: AppTextField(
        controller: _controller,
        hint: l10n.typedNumberHint,
        errorText: _error,
        prefixIcon: Icons.pin_outlined,
        textCapitalization: TextCapitalization.characters,
        monospace: true,
        onChanged: (_) {
          if (_error != null) {
            setState(() => _error = null);
          }
        },
        onSubmitted: (_) => _submit(),
      ),
    );
    final carrier = CarrierDropdown(
      value: _carrier,
      carriers: const [Carrier.other, ...CarrierBadges.order],
      nameOf: l10n.carrierName,
      label: l10n.editCarrierLabel,
      onChanged:
          (value) => setState(() {
            _carrier = value;
            _error = null;
          }),
    );
    final button = AppButton(
      label: l10n.typedNumberButton,
      icon: Icons.search,
      busy: _busy,
      expand: !desktop,
      onPressed: _submit,
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.typedNumberTitle, style: textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(l10n.typedNumberHelp, style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.md),
          if (desktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: field),
                const SizedBox(width: AppSpacing.md),
                SizedBox(width: 260, child: carrier),
                const SizedBox(width: AppSpacing.md),
                Padding(padding: const EdgeInsets.only(top: 4), child: button),
              ],
            )
          else ...[
            field,
            const SizedBox(height: AppSpacing.sm),
            carrier,
            const SizedBox(height: AppSpacing.sm),
            button,
          ],
        ],
      ),
    );
  }
}
