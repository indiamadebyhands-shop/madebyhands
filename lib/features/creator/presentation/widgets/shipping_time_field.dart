import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// "Estimated shipping timeline": a list of common choices, or a number of
/// days or months the creator types in. [controller] always holds the text
/// buyers will read, such as `5 days`, and is empty until the answer is
/// complete.
class ShippingTimeField extends StatefulWidget {
  final TextEditingController controller;

  const ShippingTimeField({super.key, required this.controller});

  static const presets = [
    '2 days',
    '3 days',
    '5 days',
    '7 days',
    '10 days',
    '15 days',
    '1 month',
  ];

  /// The text for a typed-in timeline, or empty when [amount] is not a number
  /// above zero.
  static String customText(String amount, {required bool months}) {
    final count = int.tryParse(amount.trim()) ?? 0;
    if (count <= 0) return '';
    return '$count ${months ? 'month' : 'day'}${count == 1 ? '' : 's'}';
  }

  @override
  State<ShippingTimeField> createState() => _ShippingTimeFieldState();
}

class _ShippingTimeFieldState extends State<ShippingTimeField> {
  static const _custom = 'custom';
  static final _simple = RegExp(r'^(\d+) (day|month)s?$');

  final _amount = TextEditingController();
  bool _months = false;
  String? _choice;

  /// The product's existing wording when it is neither a preset nor a plain
  /// number of days or months. It stays available, so editing another part of
  /// the product does not force a new answer.
  String? _earlierText;

  /// What this field last wrote, to tell its own changes from outside ones
  /// (a restored draft, "Start over").
  String? _written;

  /// Rebuilds the inputs from scratch after an outside change.
  int _resets = 0;

  @override
  void initState() {
    super.initState();
    _read();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _amount.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (widget.controller.text == _written) return;
    setState(() {
      _read();
      _resets++;
    });
  }

  void _read() {
    final text = widget.controller.text.trim();
    _written = widget.controller.text;
    _earlierText = null;
    _amount.clear();
    _months = false;
    final match = _simple.firstMatch(text);
    if (text.isEmpty) {
      _choice = null;
    } else if (ShippingTimeField.presets.contains(text)) {
      _choice = text;
    } else if (match != null) {
      _choice = _custom;
      _amount.text = match[1]!;
      _months = match[2] == 'month';
    } else {
      _choice = _earlierText = text;
    }
  }

  void _write() {
    _written = _choice == _custom
        ? ShippingTimeField.customText(_amount.text, months: _months)
        : _choice ?? '';
    widget.controller.text = _written!;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      key: ValueKey(_resets),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _choice,
          decoration: const InputDecoration(
            labelText: 'Estimated shipping timeline *',
            prefixIcon: Icon(Icons.schedule_outlined),
          ),
          items: [
            if (_earlierText case final text?)
              DropdownMenuItem(
                value: text,
                child: Text(text, overflow: TextOverflow.ellipsis),
              ),
            for (final preset in ShippingTimeField.presets)
              DropdownMenuItem(value: preset, child: Text(preset)),
            const DropdownMenuItem(
              value: _custom,
              child: Text(
                'Enter your custom timeline',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          onChanged: (choice) => setState(() {
            _choice = choice;
            _write();
          }),
          validator: (choice) =>
              choice == null ? 'Choose an estimated shipping timeline' : null,
        ),
        if (_choice == _custom) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Number *',
                    hintText: 'e.g. 12',
                    errorMaxLines: 2,
                  ),
                  onChanged: (_) => _write(),
                  validator: (value) =>
                      ShippingTimeField.customText(
                        value ?? '',
                        months: _months,
                      ).isEmpty
                      ? 'Enter a number above 0'
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<bool>(
                  isExpanded: true,
                  initialValue: _months,
                  items: const [
                    DropdownMenuItem(value: false, child: Text('Days')),
                    DropdownMenuItem(value: true, child: Text('Months')),
                  ],
                  onChanged: (months) => setState(() {
                    _months = months ?? false;
                    _write();
                  }),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
