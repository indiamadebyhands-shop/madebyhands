import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:flutter/services.dart';
import 'package:madebyhands/core/constants/indian_states.dart';
import 'package:madebyhands/core/widgets/discard_guard.dart';
import 'package:madebyhands/core/services/address_lookup_service.dart';
import 'package:madebyhands/features/buyer/domain/entities/saved_address.dart';
import 'package:madebyhands/features/buyer/domain/repositories/buyer_repository.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_back_button.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_empty_state.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_heading.dart';
import 'package:madebyhands/features/web/web_kit.dart';
import 'package:madebyhands/features/web/web_shell.dart';

part 'saved_addresses_web.dart';

Future<SavedAddress?> showSavedAddressForm(
  BuildContext context, {
  SavedAddress? existing,
  AddressLookupService? lookupService,
}) => showModalBottomSheet<SavedAddress>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  // Dragging it away would skip the question about unsaved changes.
  enableDrag: false,
  builder: (_) => _AddressForm(address: existing, lookupService: lookupService),
);

class SavedAddressesPage extends StatelessWidget {
  final String userId;
  final BuyerRepository repository;

  const SavedAddressesPage({
    super.key,
    required this.userId,
    required this.repository,
  });

  @override
  Widget build(BuildContext context) => BuyerBackground(
    maxWidth: webMaxWidth(context),
    child: _SavedAddressesBody(page: this),
  );
}

/// Holds the page state below [BuyerBackground], so dialogs and sheets opened
/// from the state's own context inherit the buyer theme.
class _SavedAddressesBody extends StatefulWidget {
  final SavedAddressesPage page;

  const _SavedAddressesBody({required this.page});

  @override
  State<_SavedAddressesBody> createState() => _SavedAddressesPageState();
}

class _SavedAddressesPageState extends State<_SavedAddressesBody> {
  late final Stream<List<SavedAddress>> _addresses = widget.page.repository
      .watchAddresses(widget.page.userId);

  String get userId => widget.page.userId;
  BuyerRepository get repository => widget.page.repository;

  @override
  Widget build(BuildContext context) {
    if (isWebPage(context)) {
      return StreamBuilder<List<SavedAddress>>(
        stream: _addresses,
        builder: (_, snapshot) => _WebAddresses(
          page: this,
          addresses: snapshot.data,
          error: snapshot.hasError
              ? friendlyErrorMessage(snapshot.error!)
              : null,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: const BuyerBackButton(),
        title: const Text('Saved addresses'),
      ),
      body: StreamBuilder<List<SavedAddress>>(
        stream: _addresses,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return BuyerEmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Could not load addresses',
              message: friendlyErrorMessage(snapshot.error!),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final addresses = snapshot.data!;
          if (addresses.isEmpty) {
            return const BuyerEmptyState(
              icon: Icons.location_on_outlined,
              title: 'No saved addresses',
              message: 'Add an address for quicker checkout.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            itemCount: addresses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final address = addresses[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 4, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: BuyerHeading(
                                    address.label,
                                    size: 16,
                                    color: BuyerColors.ink,
                                    weight: FontWeight.w700,
                                    maxLines: 1,
                                  ),
                                ),
                                if (address.isDefault) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: BuyerColors.blush,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'Default',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: BuyerColors.maroon,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Address options',
                            icon: const Icon(Icons.more_vert),
                            onSelected: (value) async {
                              if (value == 'edit') {
                                await _edit(context, address);
                              } else if (value == 'delete') {
                                await _confirmDelete(context, address);
                              } else if (value == 'default') {
                                await _saveAddress(
                                  context,
                                  address.copyWith(isDefault: true),
                                );
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                              if (!address.isDefault)
                                const PopupMenuItem(
                                  value: 'default',
                                  child: Text('Make default'),
                                ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              address.recipientName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              address.formatted,
                              style: const TextStyle(
                                height: 1.45,
                                color: BuyerColors.body,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              address.phone,
                              style: const TextStyle(color: BuyerColors.body),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Add address'),
      ),
    );
  }

  /// Adds an address, or changes [existing].
  Future<void> _edit(BuildContext context, [SavedAddress? existing]) async {
    final address = await showSavedAddressForm(context, existing: existing);
    if (address != null && context.mounted) {
      await _saveAddress(context, address);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SavedAddress address,
  ) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Delete address?'),
            content: Text('Remove your ${address.label} address?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    try {
      await repository.deleteAddress(userId, address.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not delete address: ${friendlyErrorMessage(error)}',
          ),
        ),
      );
    }
  }

  Future<void> _saveAddress(BuildContext context, SavedAddress address) async {
    try {
      await repository.saveAddress(userId, address);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not save address: ${friendlyErrorMessage(error)}',
          ),
        ),
      );
    }
  }
}

class _AddressForm extends StatefulWidget {
  final SavedAddress? address;
  final AddressLookupService? lookupService;

  const _AddressForm({this.address, this.lookupService});

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  final _formKey = GlobalKey<FormState>();
  late final _label = TextEditingController(
    text: widget.address?.label ?? 'Home',
  );
  late final _name = TextEditingController(
    text: widget.address?.recipientName ?? '',
  );
  late final _phone = TextEditingController(text: widget.address?.phone ?? '');
  late final _line = TextEditingController(
    text: widget.address?.addressLine ?? '',
  );
  late final _city = TextEditingController(text: widget.address?.city ?? '');
  late final _postalCode = TextEditingController(
    text: widget.address?.postalCode ?? '',
  );
  late bool _isDefault = widget.address?.isDefault ?? false;

  late final AddressLookupService _lookup =
      widget.lookupService ?? AddressLookupService();

  /// What the last lookup filled in, so a newer lookup may replace it but
  /// never overwrites something the buyer typed themselves.
  String _autoCity = '';
  String? _autoState;
  String? _lookedUpPin;
  bool _lookingUpPin = false;
  String? _pinMessage;
  bool _locating = false;
  String? _locationMessage;

  late final String _savedForm;

  String get _formContents => [
    for (final field in [_label, _name, _phone, _line, _city, _postalCode])
      field.text.trim(),
    _state,
    _isDefault,
  ].join('\n');

  @override
  void initState() {
    super.initState();
    _savedForm = _formContents;
  }

  static final _addressLineChars = RegExp(r'[^a-zA-Z0-9\s,./#-]');
  static final _cityChars = RegExp(r'[^a-zA-Z\s]');

  static String _clean(String value, RegExp disallowed, int maxLength) {
    final cleaned = value
        .replaceAll(disallowed, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(' ,', ',')
        .trim();
    return cleaned.length > maxLength
        ? cleaned.substring(0, maxLength).trim()
        : cleaned;
  }

  void _fill(AddressSuggestion suggestion, {required bool replaceTyped}) {
    final city = _clean(suggestion.city, _cityChars, 40);
    if (city.isNotEmpty &&
        (replaceTyped ||
            _city.text.trim().isEmpty ||
            _city.text.trim() == _autoCity)) {
      _city.text = city;
      _autoCity = city;
    }
    final state = suggestion.state;
    if (state != null &&
        (replaceTyped || _state == null || _state == _autoState)) {
      _state = state;
      _autoState = state;
    }
  }

  Future<void> _onPostalCodeChanged(String value) async {
    final pin = value.trim();
    if (pin.length != 6) {
      if (_pinMessage != null || _lookedUpPin != null) {
        setState(() {
          _pinMessage = null;
          _lookedUpPin = null;
        });
      }
      return;
    }
    if (pin == _lookedUpPin) return;
    _lookedUpPin = pin;
    setState(() {
      _lookingUpPin = true;
      _pinMessage = null;
    });
    try {
      final suggestion = await _lookup.fromPincode(pin);
      if (!mounted || _postalCode.text.trim() != pin) return;
      setState(() {
        _fill(suggestion, replaceTyped: false);
        _pinMessage = [
          suggestion.city,
          suggestion.state ?? '',
        ].where((part) => part.isNotEmpty).join(', ');
      });
    } on AddressLookupException catch (error) {
      if (mounted) setState(() => _pinMessage = error.message);
    } catch (_) {
      if (mounted) setState(() => _pinMessage = null);
    } finally {
      if (mounted) setState(() => _lookingUpPin = false);
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _locating = true;
      _locationMessage = null;
    });
    try {
      final suggestion = await _lookup.fromCurrentLocation();
      if (!mounted) return;
      setState(() {
        final line = _clean(suggestion.addressLine, _addressLineChars, 150);
        if (line.isNotEmpty) _line.text = line;
        if (suggestion.postalCode.length == 6) {
          _postalCode.text = suggestion.postalCode;
          _lookedUpPin = suggestion.postalCode;
          _pinMessage = null;
        }
        _fill(suggestion, replaceTyped: true);
        _locationMessage =
            'Filled from your location. Please add your house or flat '
            'number and check the details.';
      });
    } on AddressLookupException catch (error) {
      if (mounted) setState(() => _locationMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _locationMessage =
              'Could not get your location. Please type the address.',
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// The stored value may be free text from before this field became a
  /// dropdown (or casing may differ); only preselect it if it matches one of
  /// the canonical names, otherwise leave unselected rather than crash.
  late String? _state = _matchKnownState(widget.address?.state);

  static String? _matchKnownState(String? stored) {
    final trimmed = (stored ?? '').trim().toLowerCase();
    if (trimmed.isEmpty) return null;
    for (final name in kIndianStatesAndUnionTerritories) {
      if (name.toLowerCase() == trimmed) return name;
    }
    return null;
  }

  @override
  void dispose() {
    for (final controller in [
      _label,
      _name,
      _phone,
      _line,
      _city,
      _postalCode,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DiscardGuard(
      hasChanges: () => _formContents != _savedForm,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.viewInsetsOf(context).bottom +
              MediaQuery.paddingOf(context).bottom +
              20,
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            shrinkWrap: true,
            children: [
              Row(
                children: [
                  Expanded(
                    child: BuyerHeading(
                      widget.address == null ? 'Add address' : 'Edit address',
                      size: 21,
                    ),
                  ),
                  const SheetCloseButton(),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _locating ? null : _useCurrentLocation,
                icon: _locating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location, size: 18),
                label: Text(
                  _locating
                      ? 'Finding your location…'
                      : 'Use my current location',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
              if (_locationMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _locationMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: BuyerColors.body,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              _field(
                _label,
                'Label (Home, Work)',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
                  LengthLimitingTextInputFormatter(20),
                ],
              ),
              _field(
                _name,
                'Recipient name',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s.-]')),
                  LengthLimitingTextInputFormatter(50),
                ],
              ),
              _field(
                _phone,
                'Phone number',
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                validator: (v) {
                  final digits = v?.replaceAll(RegExp(r'\D'), '') ?? '';
                  if (digits.isEmpty) return 'Required';
                  if (digits.length != 10) {
                    return 'Must be a 10-digit mobile number';
                  }
                  return null;
                },
              ),
              _field(
                _line,
                'Address line',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[a-zA-Z0-9\s,./#-]'),
                  ),
                  LengthLimitingTextInputFormatter(150),
                ],
              ),
              _field(
                _postalCode,
                'Postal code',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: _onPostalCodeChanged,
                helperText:
                    _pinMessage ?? 'City and state fill in from the PIN',
                suffixIcon: _lookingUpPin
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
                validator: (v) {
                  final digits = v?.replaceAll(RegExp(r'\D'), '') ?? '';
                  if (digits.isEmpty) return 'Required';
                  if (digits.length != 6) {
                    return 'Must be a 6-digit postal code';
                  }
                  return null;
                },
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      _city,
                      'City',
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-Z\s]'),
                        ),
                        LengthLimitingTextInputFormatter(40),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<String>(
                        // Rebuilt when a lookup picks the state.
                        key: ValueKey(_state),
                        initialValue: _state,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'State'),
                        items: kIndianStatesAndUnionTerritories
                            .map(
                              (name) => DropdownMenuItem(
                                value: name,
                                child: Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => _state = value),
                        validator: (value) =>
                            value == null || value.isEmpty ? 'Required' : null,
                      ),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.only(left: 4),
                title: const Text('Make this my default address'),
                value: _isDefault,
                onChanged: (value) => setState(() => _isDefault = value),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _submit,
                child: const Text('Save address'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
    String? helperText,
    Widget? suffixIcon,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        suffixIcon: suffixIcon,
      ),
      validator:
          validator ??
          (value) => value == null || value.trim().isEmpty ? 'Required' : null,
    ),
  );

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      SavedAddress(
        id: widget.address?.id ?? '',
        label: _label.text.trim(),
        recipientName: _name.text.trim(),
        phone: _phone.text.trim(),
        addressLine: _line.text.trim(),
        city: _city.text.trim(),
        state: _state ?? '',
        postalCode: _postalCode.text.trim(),
        isDefault: _isDefault,
      ),
    );
  }
}
