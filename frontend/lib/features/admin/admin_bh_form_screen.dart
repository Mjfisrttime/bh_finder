import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/models/models.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import 'admin_repository.dart';

/// Admin form for creating or editing a boarding house, organized into
/// architectural numbered sections (`01 Ownership & Details`, `02 Property Location`),
/// including Owner assignment/reassignment, City picker (known + custom),
/// PH contact validation, and interactive [LocationPickerWidget] edit hydration.
class AdminBhFormScreen extends ConsumerStatefulWidget {
  const AdminBhFormScreen({
    super.key,
    this.boardingHouseId,
  });

  final int? boardingHouseId;

  bool get isEditing => boardingHouseId != null;

  @override
  ConsumerState<AdminBhFormScreen> createState() => _AdminBhFormScreenState();
}

class _AdminBhFormScreenState extends ConsumerState<AdminBhFormScreen> {
  static const String _customCitySentinel = '__custom__';
  static final RegExp _phPhoneRegex = RegExp(r'^(09\d{9}|\+639\d{9})$');
  static final List<String> _knownCityChoices = AppConfig.knownCities
      .where((c) => c.trim().toLowerCase() != 'other')
      .toList(growable: false);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _customCityController = TextEditingController();
  final TextEditingController _barangayController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  List<AdminOwnerSummary> _owners = const <AdminOwnerSummary>[];
  BoardingHouseModel? _existingHouse;

  int? _selectedOwnerId;
  String _selectedCityOption = _knownCityChoices.isNotEmpty
      ? _knownCityChoices.first
      : _customCitySentinel;
  double? _latitude;
  double? _longitude;

  bool _isLoading = true;
  bool _isSaving = false;
  Object? _loadError;
  String? _submitError;
  String? _locationError;
  Map<String, List<String>> _fieldErrors = const <String, List<String>>{};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void didUpdateWidget(covariant AdminBhFormScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boardingHouseId != widget.boardingHouseId) {
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customCityController.dispose();
    _barangayController.dispose();
    _addressController.dispose();
    _contactController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
      _submitError = null;
      _locationError = null;
      _fieldErrors = const <String, List<String>>{};
    });

    try {
      final repo = ref.read(adminRepositoryProvider);
      if (widget.isEditing) {
        final results = await Future.wait<dynamic>(<Future<dynamic>>[
          repo.getOwners(),
          repo.getBoardingHouse(widget.boardingHouseId!),
        ]);
        if (!mounted) return;
        final owners = results[0] as List<AdminOwnerSummary>;
        final house = results[1] as BoardingHouseModel;
        _hydrateForm(owners: owners, house: house);
      } else {
        final owners = await repo.getOwners();
        if (!mounted) return;
        _hydrateForm(owners: owners, house: null);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  void _hydrateForm({
    required List<AdminOwnerSummary> owners,
    required BoardingHouseModel? house,
  }) {
    final normalizedOwners = List<AdminOwnerSummary>.from(owners);

    if (house != null) {
      final ownerPresent = normalizedOwners.any((o) => o.id == house.ownerId);
      if (!ownerPresent && house.ownerId > 0) {
        normalizedOwners.insert(
          0,
          AdminOwnerSummary(
            id: house.ownerId,
            email: house.ownerEmail ?? '',
            fullName: house.ownerName ?? 'Owner #${house.ownerId}',
            boardingHousesCount: 1,
            roomsCount: house.roomsCount,
          ),
        );
      }

      _nameController.text = house.name;
      _barangayController.text = house.barangay ?? '';
      _addressController.text = house.address;
      _contactController.text = house.contactNumber ?? '';
      _descriptionController.text = house.description ?? '';

      final rawCity = house.city.trim();
      final matchedKnown = _knownCityChoices.firstWhere(
        (c) => c.toLowerCase() == rawCity.toLowerCase(),
        orElse: () => '',
      );
      if (matchedKnown.isNotEmpty) {
        _selectedCityOption = matchedKnown;
        _customCityController.clear();
      } else if (rawCity.isNotEmpty) {
        _selectedCityOption = _customCitySentinel;
        _customCityController.text = rawCity;
      } else {
        _selectedCityOption = _knownCityChoices.isNotEmpty
            ? _knownCityChoices.first
            : _customCitySentinel;
        _customCityController.clear();
      }

      _selectedOwnerId = house.ownerId > 0 ? house.ownerId : null;
      _latitude = house.latitude;
      _longitude = house.longitude;
    } else {
      _nameController.clear();
      _customCityController.clear();
      _barangayController.clear();
      _addressController.clear();
      _contactController.clear();
      _descriptionController.clear();
      _selectedCityOption = _knownCityChoices.isNotEmpty
          ? _knownCityChoices.first
          : _customCitySentinel;
      _selectedOwnerId = normalizedOwners.length == 1
          ? normalizedOwners.first.id
          : null;
      _latitude = null;
      _longitude = null;
    }

    setState(() {
      _owners = normalizedOwners;
      _existingHouse = house;
      _isLoading = false;
    });
  }

  String? _serverError(String field) {
    final errors = _fieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  void _clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      setState(() {
        final next = Map<String, List<String>>.from(_fieldErrors);
        next.remove(field);
        _fieldErrors = next;
      });
    }
  }

  String _resolvedCity() {
    if (_selectedCityOption == _customCitySentinel) {
      return _customCityController.text.trim();
    }
    return _selectedCityOption.trim();
  }

  String? _validatePhilippinePhone(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) {
      return 'Contact number is required.';
    }
    if (!_phPhoneRegex.hasMatch(raw)) {
      return 'Use PH mobile format: 09XXXXXXXXX or +639XXXXXXXXX.';
    }
    return null;
  }

  Future<void> _submit() async {
    setState(() {
      _submitError = null;
      _locationError = null;
      _fieldErrors = const <String, List<String>>{};
    });

    final formValid = _formKey.currentState?.validate() ?? false;

    String? locError;
    if (_latitude == null || _longitude == null) {
      locError =
          'Please pin the boarding house location on the map (search or click the map).';
    } else if (!AppConfig.isWithinPhilippines(_latitude!, _longitude!)) {
      locError =
          'Selected coordinates are outside the Philippines bounding area (Lat 4.5–21.5, Lng 116.0–127.5).';
    }

    if (locError != null) {
      setState(() => _locationError = locError);
    }

    if (!formValid || locError != null) {
      return;
    }

    final payload = <String, dynamic>{
      'owner_id': _selectedOwnerId,
      'name': _nameController.text.trim(),
      'city': _resolvedCity(),
      'barangay': _barangayController.text.trim(),
      'address': _addressController.text.trim(),
      'contact_number': _contactController.text.trim(),
      'description': _descriptionController.text.trim(),
      'latitude': _latitude,
      'longitude': _longitude,
    };

    setState(() => _isSaving = true);

    try {
      final repo = ref.read(adminRepositoryProvider);
      if (widget.isEditing) {
        await repo.updateBoardingHouse(widget.boardingHouseId!, payload);
      } else {
        await repo.createBoardingHouse(payload);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Boarding house updated successfully.'
                : 'Boarding house created successfully.',
          ),
          backgroundColor: AppColors.successDark,
        ),
      );
      context.go('/admin/boarding-houses');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _submitError = error.detailedMessage;
        _fieldErrors = error.fieldErrors;
        _locationError =
            error.firstErrorFor('latitude') ?? error.firstErrorFor('longitude');
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _submitError = 'Failed to save boarding house: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return LoadingView(
        message: widget.isEditing
            ? 'Loading boarding house details...'
            : 'Loading owners directory...',
      );
    }

    if (_loadError != null) {
      return ErrorStateView(
        title: 'Unable to load form',
        error: _loadError,
        onRetry: _loadInitialData,
      );
    }

    final mobile = isMobile(context);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 16 : 28,
        vertical: 24,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.maxContentWidth,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Top Back + Editorial Header
                Wrap(
                  spacing: 14,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: () =>
                              context.go('/admin/boarding-houses'),
                          icon: const Icon(Icons.arrow_back_rounded, size: 17),
                          label: const Text('Back'),
                        ),
                        const SizedBox(width: 16),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                widget.isEditing
                                    ? 'PROPERTY CONFIGURATION'
                                    : 'NEW PROPERTY REGISTRATION',
                                style: AppTypography.eyebrow(),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.isEditing
                                    ? 'Edit Boarding House'
                                    : 'Add New Boarding House',
                                style: AppTypography.display(
                                  mobile ? 21 : 24,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (_existingHouse != null) ...<Widget>[
                                const SizedBox(height: 2),
                                Text(
                                  'ID #${_existingHouse!.id} • ${_existingHouse!.name}',
                                  style: AppTypography.mono(
                                    12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (widget.isEditing && _existingHouse != null)
                      OutlinedButton.icon(
                        onPressed: () => context.go(
                          '/admin/boarding-houses/${_existingHouse!.id}/rooms',
                        ),
                        icon: const Icon(
                          Icons.meeting_room_outlined,
                          size: 17,
                        ),
                        label: Text(
                          'Manage Rooms (${_existingHouse!.roomsCount})',
                        ),
                      ),
                  ],
                ),

                if (_submitError != null) ...<Widget>[
                  const SizedBox(height: 16),
                  _FormErrorBanner(message: _submitError!),
                ],

                if (_owners.isEmpty) ...<Widget>[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.warningLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Row(
                      children: <Widget>[
                        Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.warningDark,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'No registered owners found. An owner account is required before creating a boarding house.',
                            style: TextStyle(
                              color: AppColors.warningDark,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 22),

                // Two-column architectural sectioned layout
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 960;
                    final detailsCard = _buildDetailsCard(context);
                    final locationCard = _buildLocationCard(context);

                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 6, child: detailsCard),
                          const SizedBox(width: 20),
                          Expanded(flex: 6, child: locationCard),
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        detailsCard,
                        const SizedBox(height: 20),
                        locationCard,
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Form Action Footer
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.card,
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        widget.isEditing
                            ? 'Changes take effect immediately across search & map.'
                            : 'You can add rooms immediately after saving this property.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          OutlinedButton(
                            onPressed: _isSaving
                                ? null
                                : () => context.go('/admin/boarding-houses'),
                            child: const Text('Cancel'),
                          ),
                          GradientButton(
                            label: widget.isEditing
                                ? 'Save Changes'
                                : 'Create Boarding House',
                            icon: widget.isEditing
                                ? Icons.save_outlined
                                : Icons.add_business_rounded,
                            isLoading: _isSaving,
                            onPressed: _owners.isEmpty ? null : _submit,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsCard(BuildContext context) {
    final isCustomCity = _selectedCityOption == _customCitySentinel;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const _ArchitecturalSectionHeader(
            index: '01',
            title: 'Ownership & Details',
            subtitle: 'Assign ownership and enter property contact metadata.',
            accentColor: AppColors.primary,
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 20),

          // Owner Selector (required, allows reassignment in edit mode)
          DropdownButtonFormField<int>(
            key: ValueKey<String>(
              'owner_select_${_selectedOwnerId}_${_owners.length}',
            ),
            initialValue: _selectedOwnerId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Assigned Owner *',
              hintText: 'Select boarding house owner',
              prefixIcon: const Icon(Icons.person_outline_rounded),
              errorText: _serverError('owner_id'),
              helperText: widget.isEditing
                  ? 'You can reassign this property to another registered owner.'
                  : null,
            ),
            items: _owners
                .map(
                  (owner) => DropdownMenuItem<int>(
                    value: owner.id,
                    child: Text(
                      owner.email.isNotEmpty
                          ? '${owner.fullName} (${owner.email})'
                          : owner.fullName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            validator: (value) {
              if (value == null || value <= 0) {
                return 'Please select an owner for this boarding house.';
              }
              return null;
            },
            onChanged: (value) {
              setState(() => _selectedOwnerId = value);
              _clearFieldError('owner_id');
            },
          ),
          const SizedBox(height: 16),

          // Boarding House Name (max 100)
          TextFormField(
            controller: _nameController,
            maxLength: 100,
            onChanged: (_) => _clearFieldError('name'),
            decoration: InputDecoration(
              labelText: 'Boarding House Name *',
              hintText: 'e.g., Sunrise Student Residences',
              prefixIcon: const Icon(Icons.apartment_rounded),
              errorText: _serverError('name'),
            ),
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) {
                return 'Boarding house name is required.';
              }
              if (text.length > 100) {
                return 'Name must be 100 characters or fewer.';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),

          // City Dropdown + Custom City support (excludes duplicate 'Other')
          DropdownButtonFormField<String>(
            key: ValueKey<String>('city_select_$_selectedCityOption'),
            initialValue: _selectedCityOption,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'City / Municipality *',
              prefixIcon: const Icon(Icons.location_city_rounded),
              errorText: !isCustomCity ? _serverError('city') : null,
            ),
            items: <DropdownMenuItem<String>>[
              ..._knownCityChoices.map(
                (city) => DropdownMenuItem<String>(
                  value: city,
                  child: Text(city),
                ),
              ),
              const DropdownMenuItem<String>(
                value: _customCitySentinel,
                child: Text('Custom city name...'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _selectedCityOption = value);
              _clearFieldError('city');
            },
          ),

          if (isCustomCity) ...<Widget>[
            const SizedBox(height: 12),
            TextFormField(
              controller: _customCityController,
              maxLength: 100,
              onChanged: (_) => _clearFieldError('city'),
              decoration: InputDecoration(
                labelText: 'Specify City / Municipality *',
                hintText: 'e.g., Bislig City, Butuan City',
                prefixIcon: const Icon(Icons.edit_location_alt_outlined),
                errorText: _serverError('city'),
              ),
              validator: (value) {
                if (_selectedCityOption == _customCitySentinel &&
                    (value == null || value.trim().isEmpty)) {
                  return 'Please enter a city or municipality name.';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 16),

          // Barangay (optional)
          TextFormField(
            controller: _barangayController,
            maxLength: 100,
            onChanged: (_) => _clearFieldError('barangay'),
            decoration: InputDecoration(
              labelText: 'Barangay (Optional)',
              hintText: 'e.g., Bag-ong Lungsod, Telaje',
              prefixIcon: const Icon(Icons.map_outlined),
              errorText: _serverError('barangay'),
              counterText: '',
            ),
          ),
          const SizedBox(height: 16),

          // Street / Full Address
          TextFormField(
            controller: _addressController,
            maxLines: 2,
            maxLength: 500,
            onChanged: (_) => _clearFieldError('address'),
            decoration: InputDecoration(
              labelText: 'Street / Complete Address *',
              hintText: 'e.g., Purok 3, Osmeña Street near NEMSU Gate',
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 22),
                child: Icon(Icons.home_outlined),
              ),
              errorText: _serverError('address'),
            ),
            validator: (value) {
              final trimmed = (value ?? '').trim();
              if (trimmed.isEmpty) {
                return 'Complete street address is required.';
              }
              if (trimmed.length > 500) {
                return 'Address must be 500 characters or fewer.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Contact Number (exact PH validation)
          TextFormField(
            controller: _contactController,
            keyboardType: TextInputType.phone,
            maxLength: 20,
            onChanged: (_) => _clearFieldError('contact_number'),
            decoration: InputDecoration(
              labelText: 'Contact Number *',
              hintText: '09171234567 or +639171234567',
              helperText:
                  'Format: 11 digits starting with 09, or +639XXXXXXXXX',
              prefixIcon: const Icon(Icons.phone_outlined),
              errorText: _serverError('contact_number'),
              counterText: '',
            ),
            validator: _validatePhilippinePhone,
          ),
          const SizedBox(height: 16),

          // Description
          TextFormField(
            controller: _descriptionController,
            maxLines: 4,
            maxLength: 2000,
            onChanged: (_) => _clearFieldError('description'),
            decoration: InputDecoration(
              labelText: 'Description (Optional)',
              hintText:
                  'Highlight nearby schools/landmarks, house rules, curfew, or utilities...',
              alignLabelWithHint: true,
              errorText: _serverError('description'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(BuildContext context) {
    final hasPin = _latitude != null && _longitude != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _ArchitecturalSectionHeader(
            index: '02',
            title: 'Property Location',
            subtitle:
                'Search an address or click the map to set verified GPS coordinates.',
            accentColor: AppColors.secondary,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
              decoration: BoxDecoration(
                color: hasPin ? AppColors.successLight : AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: hasPin
                      ? AppColors.success.withValues(alpha: 0.28)
                      : AppColors.border,
                ),
              ),
              child: Text(
                hasPin
                    ? '${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}'
                    : 'No GPS pin',
                style: AppTypography.mono(
                  11.2,
                  fontWeight: FontWeight.w600,
                  color: hasPin ? AppColors.successDark : AppColors.textMuted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 18),
          LocationPickerWidget(
            initialLatitude: _latitude,
            initialLongitude: _longitude,
            height: 410,
            onLocationChanged: (lat, lng) {
              setState(() {
                _latitude = lat;
                _longitude = lng;
                _locationError = null;
              });
              _clearFieldError('latitude');
              _clearFieldError('longitude');
            },
            onAddressSelected: (GeocodeResult result) {
              if (_addressController.text.trim().isEmpty) {
                _addressController.text = result.displayName;
                _clearFieldError('address');
              }
            },
          ),
          if (_locationError != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppColors.dangerDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _locationError!,
                      style: const TextStyle(
                        color: AppColors.dangerDark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ArchitecturalSectionHeader extends StatelessWidget {
  const _ArchitecturalSectionHeader({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    this.trailing,
  });

  final String index;
  final String title;
  final String subtitle;
  final Color accentColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: accentColor.withValues(alpha: 0.25)),
              ),
              alignment: Alignment.center,
              child: Text(
                index,
                style: AppTypography.mono(
                  14,
                  fontWeight: FontWeight.w700,
                  color: accentColor == AppColors.secondary
                      ? AppColors.secondaryDark
                      : accentColor,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: AppTypography.display(18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ?trailing,
      ],
    );
  }
}

class _FormErrorBanner extends StatelessWidget {
  const _FormErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.dangerDark,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.dangerDark,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
