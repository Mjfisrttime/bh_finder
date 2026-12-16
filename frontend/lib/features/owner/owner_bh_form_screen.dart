import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/models/models.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import 'owner_repository.dart';

/// Add & Edit Boarding House screen with architectural sectioned cards,
/// interactive [LocationPickerWidget], Philippines coordinate bounds validation,
/// and 422 inline field error mapping.
class OwnerBhFormScreen extends ConsumerStatefulWidget {
  const OwnerBhFormScreen({super.key, this.boardingHouseId});

  final int? boardingHouseId;

  bool get isEditMode => boardingHouseId != null;

  @override
  ConsumerState<OwnerBhFormScreen> createState() => _OwnerBhFormScreenState();
}

class _OwnerBhFormScreenState extends ConsumerState<OwnerBhFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _customCityController = TextEditingController();
  final TextEditingController _barangayController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  static final RegExp _phPhoneRegex = RegExp(r'^(09\d{9}|\+639\d{9})$');

  String _selectedCity = AppConfig.knownCities.first;
  final List<String> _cityOptions = <String>[...AppConfig.knownCities];

  double? _latitude;
  double? _longitude;
  String? _lastSearchedAddress;
  String? _locationError;

  bool _isLoadingInitial = false;
  bool _isSubmitting = false;
  Object? _loadError;
  String? _submitError;
  Map<String, List<String>> _fieldErrors = const <String, List<String>>{};

  @override
  void initState() {
    super.initState();
    if (widget.isEditMode) {
      _loadExistingBoardingHouse();
    }
  }

  @override
  void didUpdateWidget(covariant OwnerBhFormScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.boardingHouseId != widget.boardingHouseId) {
      _resetFormState();
      if (widget.isEditMode) {
        _loadExistingBoardingHouse();
      }
    }
  }

  void _resetFormState() {
    _nameController.clear();
    _customCityController.clear();
    _barangayController.clear();
    _addressController.clear();
    _contactController.clear();
    _descriptionController.clear();
    setState(() {
      _selectedCity = AppConfig.knownCities.first;
      _latitude = null;
      _longitude = null;
      _lastSearchedAddress = null;
      _locationError = null;
      _loadError = null;
      _submitError = null;
      _fieldErrors = const <String, List<String>>{};
      _isLoadingInitial = false;
      _isSubmitting = false;
    });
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

  Future<void> _loadExistingBoardingHouse() async {
    setState(() {
      _isLoadingInitial = true;
      _loadError = null;
    });

    try {
      final bh = await ref
          .read(ownerRepositoryProvider)
          .getBoardingHouse(widget.boardingHouseId!);
      if (!mounted) return;

      _nameController.text = bh.name;
      _barangayController.text = bh.barangay ?? '';
      _addressController.text = bh.address;
      _contactController.text = bh.contactNumber ?? '';
      _descriptionController.text = bh.description ?? '';

      final existingCity = bh.city.trim();
      if (existingCity.isNotEmpty) {
        if (!_cityOptions.contains(existingCity)) {
          _cityOptions.insert(_cityOptions.length - 1, existingCity);
        }
        _selectedCity = existingCity;
      }

      setState(() {
        _latitude = bh.latitude;
        _longitude = bh.longitude;
        _isLoadingInitial = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoadingInitial = false;
      });
    }
  }

  String? _serverError(String field) {
    final list = _fieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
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

  void _handleLocationChanged(double lat, double lng) {
    setState(() {
      _latitude = lat;
      _longitude = lng;
      if (AppConfig.isWithinPhilippines(lat, lng)) {
        _locationError = null;
      } else {
        _locationError =
            'Selected pin must be within Philippines bounds (Lat 4.5–21.5, Lng 116.0–127.5).';
      }
    });
    _clearFieldError('latitude');
    _clearFieldError('longitude');
  }

  void _handleAddressSelected(GeocodeResult result) {
    setState(() {
      _lastSearchedAddress = result.displayName;
      if (_addressController.text.trim().isEmpty) {
        _addressController.text = result.displayName;
        _clearFieldError('address');
      }
    });
  }

  Future<void> _submitForm() async {
    setState(() {
      _submitError = null;
      _fieldErrors = const <String, List<String>>{};
      _locationError = null;
    });

    final formValid = _formKey.currentState?.validate() ?? false;

    String? coordError;
    if (_latitude == null || _longitude == null) {
      coordError =
          'Please pin your boarding house location on the map before saving.';
    } else if (!AppConfig.isWithinPhilippines(_latitude!, _longitude!)) {
      coordError =
          'Coordinates must be within the Philippines (Lat 4.5–21.5, Lng 116.0–127.5).';
    }

    if (coordError != null) {
      setState(() => _locationError = coordError);
    }

    if (!formValid || coordError != null) {
      return;
    }

    final resolvedCity = _selectedCity == 'Other' &&
            _customCityController.text.trim().isNotEmpty
        ? _customCityController.text.trim()
        : _selectedCity;

    final payload = <String, dynamic>{
      'name': _nameController.text.trim(),
      'city': resolvedCity,
      'barangay': _barangayController.text.trim().isEmpty
          ? null
          : _barangayController.text.trim(),
      'address': _addressController.text.trim(),
      'contact_number': _contactController.text.trim(),
      'description': _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      'latitude': _latitude,
      'longitude': _longitude,
    };

    setState(() => _isSubmitting = true);

    try {
      final repo = ref.read(ownerRepositoryProvider);
      if (widget.isEditMode) {
        await repo.updateBoardingHouse(widget.boardingHouseId!, payload);
      } else {
        await repo.createBoardingHouse(payload);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.successDark,
          content: Text(
            widget.isEditMode
                ? 'Boarding house updated successfully.'
                : 'Boarding house created successfully.',
          ),
        ),
      );
      context.go('/owner/boarding-houses');
    } on ApiException catch (error) {
      if (!mounted) return;
      final coordServerError =
          error.firstErrorFor('latitude') ?? error.firstErrorFor('longitude');
      setState(() {
        _isSubmitting = false;
        _fieldErrors = error.fieldErrors;
        _submitError = error.message;
        if (coordServerError != null) {
          _locationError = coordServerError;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Unable to save boarding house: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingInitial) {
      return const LoadingView(message: 'Loading boarding house details...');
    }

    if (_loadError != null) {
      return ErrorStateView(
        title: 'Unable to load boarding house',
        error: _loadError,
        onRetry: _loadExistingBoardingHouse,
      );
    }

    final compact = isMobile(context);
    final coordsPinned = _latitude != null &&
        _longitude != null &&
        AppConfig.isWithinPhilippines(_latitude!, _longitude!);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 28,
        vertical: 24,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Top navigation row
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    TextButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : () => context.go('/owner/boarding-houses'),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Back to My Boarding Houses'),
                    ),
                    if (widget.isEditMode)
                      OutlinedButton.icon(
                        onPressed: () => context.go(
                          '/owner/boarding-houses/${widget.boardingHouseId}/rooms',
                        ),
                        icon: const Icon(Icons.meeting_room_outlined, size: 17),
                        label: const Text('Manage Rooms'),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                if (_submitError != null) ...<Widget>[
                  _FormAlertBanner(message: _submitError!),
                  const SizedBox(height: 16),
                ],

                // Section 01: Property Details Card
                Container(
                  padding: EdgeInsets.all(compact ? 18 : 26),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _IndexedSectionHeader(
                        index: '01',
                        title: 'Property Details',
                        subtitle:
                            'Enter accurate property details so seekers can easily locate and contact your boarding house.',
                      ),
                      const SizedBox(height: 18),
                      const Divider(),
                      const SizedBox(height: 20),

                      // Name
                      TextFormField(
                        controller: _nameController,
                        maxLength: 100,
                        onChanged: (_) => _clearFieldError('name'),
                        decoration: InputDecoration(
                          labelText: 'Boarding House Name *',
                          hintText: 'e.g., Sunny Side Boarding House',
                          prefixIcon: const Icon(Icons.apartment_rounded),
                          errorText: _serverError('name'),
                        ),
                        validator: (value) {
                          final trimmed = (value ?? '').trim();
                          if (trimmed.isEmpty) {
                            return 'Boarding house name is required.';
                          }
                          if (trimmed.length > 100) {
                            return 'Name cannot exceed 100 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // City + Barangay responsive row
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked = constraints.maxWidth < 600;
                          final cityField = DropdownButtonFormField<String>(
                            key: ValueKey<String>(
                              'bh_city_${_selectedCity}_${_cityOptions.length}',
                            ),
                            initialValue: _selectedCity,
                            decoration: InputDecoration(
                              labelText: 'City *',
                              prefixIcon: const Icon(
                                Icons.location_city_rounded,
                              ),
                              errorText: _serverError('city'),
                            ),
                            items: _cityOptions
                                .map(
                                  (city) => DropdownMenuItem<String>(
                                    value: city,
                                    child: Text(city),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => _selectedCity = value);
                              _clearFieldError('city');
                            },
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please select a city.';
                              }
                              return null;
                            },
                          );

                          final barangayField = TextFormField(
                            controller: _barangayController,
                            maxLength: 100,
                            onChanged: (_) => _clearFieldError('barangay'),
                            decoration: InputDecoration(
                              labelText: 'Barangay (Optional)',
                              hintText: 'e.g., Brgy. Bag-ong Lungsod',
                              prefixIcon: const Icon(Icons.map_outlined),
                              counterText: '',
                              errorText: _serverError('barangay'),
                            ),
                          );

                          if (stacked) {
                            return Column(
                              children: <Widget>[
                                cityField,
                                const SizedBox(height: 14),
                                barangayField,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(child: cityField),
                              const SizedBox(width: 14),
                              Expanded(child: barangayField),
                            ],
                          );
                        },
                      ),

                      if (_selectedCity == 'Other') ...<Widget>[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _customCityController,
                          maxLength: 100,
                          onChanged: (_) => _clearFieldError('city'),
                          decoration: const InputDecoration(
                            labelText: 'Specify City Name (Optional)',
                            hintText:
                                'Enter city name or leave blank to use "Other"',
                            prefixIcon: Icon(Icons.edit_location_alt_rounded),
                            counterText: '',
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      // Address
                      TextFormField(
                        controller: _addressController,
                        maxLength: 500,
                        onChanged: (_) => _clearFieldError('address'),
                        decoration: InputDecoration(
                          labelText: 'Complete Street Address *',
                          hintText:
                              'e.g., Purok 3, Rizal St., near City Hall',
                          prefixIcon: const Icon(Icons.place_outlined),
                          errorText: _serverError('address'),
                        ),
                        validator: (value) {
                          final trimmed = (value ?? '').trim();
                          if (trimmed.isEmpty) {
                            return 'Address is required.';
                          }
                          if (trimmed.length > 500) {
                            return 'Address cannot exceed 500 characters.';
                          }
                          return null;
                        },
                      ),

                      if (_lastSearchedAddress != null &&
                          _addressController.text.trim() !=
                              _lastSearchedAddress) ...<Widget>[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ActionChip(
                            avatar: const Icon(
                              Icons.auto_fix_high_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            label: Text(
                              'Use searched address: $_lastSearchedAddress',
                              overflow: TextOverflow.ellipsis,
                            ),
                            onPressed: () {
                              setState(() {
                                _addressController.text =
                                    _lastSearchedAddress!;
                              });
                              _clearFieldError('address');
                            },
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),

                      // Contact Number (PH Mobile)
                      TextFormField(
                        controller: _contactController,
                        keyboardType: TextInputType.phone,
                        onChanged: (_) => _clearFieldError('contact_number'),
                        decoration: InputDecoration(
                          labelText: 'Contact Number (PH Mobile) *',
                          hintText: '09171234567 or +639171234567',
                          helperText:
                              'Format: 11 digits starting with 09, or +639XXXXXXXXX',
                          prefixIcon: const Icon(Icons.phone_outlined),
                          errorText: _serverError('contact_number'),
                        ),
                        validator: (value) {
                          final cleaned = (value ?? '').trim();
                          if (cleaned.isEmpty) {
                            return 'Contact number is required.';
                          }
                          if (!_phPhoneRegex.hasMatch(cleaned)) {
                            return 'Use PH mobile format: 09XXXXXXXXX or +639XXXXXXXXX.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Description
                      TextFormField(
                        controller: _descriptionController,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: 2000,
                        onChanged: (_) => _clearFieldError('description'),
                        decoration: InputDecoration(
                          labelText: 'Description (Optional)',
                          hintText:
                              'Highlight nearby schools, curfew policy, house rules, or included utilities...',
                          alignLabelWithHint: true,
                          errorText: _serverError('description'),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Section 02: Interactive Map Coordinates & Pin Card
                Container(
                  padding: EdgeInsets.all(compact ? 18 : 26),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _IndexedSectionHeader(
                        index: '02',
                        title: 'Map Coordinates & Pin *',
                        subtitle:
                            'Search your street or click directly on the map to pin your exact boarding house coordinates.',
                        trailing: coordsPinned
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.successLight,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.success
                                        .withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    const Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 14,
                                      color: AppColors.successDark,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}',
                                      style: AppTypography.mono(
                                        11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.successDark,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(height: 18),
                      const Divider(),
                      const SizedBox(height: 18),
                      LocationPickerWidget(
                        initialLatitude: _latitude,
                        initialLongitude: _longitude,
                        height: compact ? 310 : 380,
                        onLocationChanged: _handleLocationChanged,
                        onAddressSelected: _handleAddressSelected,
                      ),
                      if (_locationError != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.dangerLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.danger.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.dangerDark,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _locationError!,
                                  style: const TextStyle(
                                    color: AppColors.dangerDark,
                                    fontSize: 13,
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
                ),

                const SizedBox(height: 22),

                // Submit / Cancel bar
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.end,
                  children: <Widget>[
                    OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => context.go('/owner/boarding-houses'),
                      child: const Text('Cancel'),
                    ),
                    GradientButton(
                      label: widget.isEditMode
                          ? 'Save Changes'
                          : 'Create Boarding House',
                      icon: widget.isEditMode
                          ? Icons.save_rounded
                          : Icons.add_home_work_rounded,
                      isLoading: _isSubmitting,
                      onPressed: _submitForm,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IndexedSectionHeader extends StatelessWidget {
  const _IndexedSectionHeader({
    required this.index,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String index;
  final String title;
  final String subtitle;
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.darkSurface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                index.toUpperCase(),
                style: AppTypography.mono(
                  12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.scaffoldBackground,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(width: 13),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: AppTypography.display(
                      19,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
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

class _FormAlertBanner extends StatelessWidget {
  const _FormAlertBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
