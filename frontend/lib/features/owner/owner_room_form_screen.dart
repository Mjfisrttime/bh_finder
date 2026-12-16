import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'owner_repository.dart';

/// Add & Edit Room screen with architectural sectioned cards, Web-safe photo
/// upload (`Uint8List` via `file_picker`), and flagship Live AI Price Preview console.
class OwnerRoomFormScreen extends ConsumerStatefulWidget {
  const OwnerRoomFormScreen({
    super.key,
    this.boardingHouseId,
    this.roomId,
  });

  final int? boardingHouseId;
  final int? roomId;

  bool get isEditMode => roomId != null;

  @override
  ConsumerState<OwnerRoomFormScreen> createState() =>
      _OwnerRoomFormScreenState();
}

class _OwnerRoomFormScreenState extends ConsumerState<OwnerRoomFormScreen> {
  static const int _maxPhotoBytes = 5 * 1024 * 1024; // 5 MB
  static const Set<String> _allowedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
  };
  static final RegExp _roomNumberRegex = RegExp(r'^[A-Za-z0-9\s\-]+$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _roomNumberController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _capacityController = TextEditingController(
    text: '1',
  );
  final TextEditingController _descriptionController = TextEditingController();

  int? _activeBhId;
  String? _bhName;
  String? _bhCity;

  String _status = 'available';
  bool _hasWifi = false;
  bool _hasAc = false;
  bool _hasBathroom = false;
  bool _hasKitchen = false;
  bool _hasParking = false;

  // Web-safe photo state
  String? _existingPhotoUrl;
  bool _removeExistingPhoto = false;
  Uint8List? _selectedPhotoBytes;
  String? _selectedPhotoName;
  String? _photoError;
  bool _isPickingPhoto = false;

  // Live AI Price Preview state
  Timer? _previewDebounce;
  int _previewRequestId = 0;
  PricePreviewResult? _pricePreview;
  bool _isLoadingPreview = false;
  String? _previewError;

  // Screen lifecycle state
  bool _isLoadingInitial = true;
  bool _isSubmitting = false;
  Object? _loadError;
  String? _submitError;
  Map<String, List<String>> _fieldErrors = const <String, List<String>>{};

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  @override
  void didUpdateWidget(covariant OwnerRoomFormScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomId != widget.roomId ||
        oldWidget.boardingHouseId != widget.boardingHouseId) {
      _previewDebounce?.cancel();
      _previewRequestId++;
      _roomNumberController.clear();
      _priceController.clear();
      _capacityController.text = '1';
      _descriptionController.clear();
      _status = 'available';
      _hasWifi = false;
      _hasAc = false;
      _hasBathroom = false;
      _hasKitchen = false;
      _hasParking = false;
      _existingPhotoUrl = null;
      _removeExistingPhoto = false;
      _selectedPhotoBytes = null;
      _selectedPhotoName = null;
      _photoError = null;
      _pricePreview = null;
      _previewError = null;
      _submitError = null;
      _fieldErrors = const <String, List<String>>{};
      _initializeForm();
    }
  }

  @override
  void dispose() {
    _previewDebounce?.cancel();
    _roomNumberController.dispose();
    _priceController.dispose();
    _capacityController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _initializeForm() async {
    setState(() {
      _isLoadingInitial = true;
      _loadError = null;
    });

    try {
      final repo = ref.read(ownerRepositoryProvider);

      if (widget.isEditMode) {
        final room = await repo.getRoom(widget.roomId!);
        if (!mounted) return;

        _activeBhId = room.bhId;
        _bhName = room.bhName;
        _bhCity = room.bhCity;
        _roomNumberController.text = room.roomNumber;
        _priceController.text = room.price % 1 == 0
            ? room.price.toInt().toString()
            : room.price.toStringAsFixed(2);
        _capacityController.text = '${room.capacity.clamp(1, 20)}';
        _descriptionController.text = room.description ?? '';

        final normalizedStatus = room.status.trim().toLowerCase();
        _status = normalizedStatus == 'occupied' ? 'occupied' : 'available';
        _hasWifi = room.hasWifi;
        _hasAc = room.hasAc;
        _hasBathroom = room.hasBathroom;
        _hasKitchen = room.hasKitchen;
        _hasParking = room.hasParking;
        _existingPhotoUrl = room.photoUrl;

        // Fetch BH name/city for context if omitted from room payload
        if ((_bhName == null || _bhName!.isEmpty) && _activeBhId != null) {
          try {
            final bh = await repo.getBoardingHouse(_activeBhId!);
            if (mounted) {
              _bhName = bh.name;
              _bhCity = bh.city;
            }
          } catch (_) {
            // Non-blocking metadata enrichment
          }
        }
      } else {
        if (widget.boardingHouseId == null) {
          throw const ApiException(
            message: 'Missing boarding house identifier for new room.',
          );
        }
        _activeBhId = widget.boardingHouseId;
        try {
          final bh = await repo.getBoardingHouse(_activeBhId!);
          if (mounted) {
            _bhName = bh.name;
            _bhCity = bh.city;
          }
        } catch (_) {
          // Proceed even if metadata header fails
        }
      }

      if (!mounted) return;
      setState(() => _isLoadingInitial = false);

      // Trigger initial AI Price Preview immediately in both Add & Edit modes
      _fetchPricePreview();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoadingInitial = false;
      });
    }
  }

  int _parsedCapacity() {
    final parsed = int.tryParse(_capacityController.text.trim()) ?? 1;
    return parsed.clamp(1, 20);
  }

  void _schedulePricePreview() {
    _previewDebounce?.cancel();
    _previewDebounce = Timer(const Duration(milliseconds: 500), () {
      _fetchPricePreview();
    });
  }

  Future<void> _fetchPricePreview() async {
    final bhId = _activeBhId;
    if (bhId == null || !mounted) return;

    final requestId = ++_previewRequestId;
    setState(() {
      _isLoadingPreview = true;
      _previewError = null;
    });

    try {
      final result = await ref
          .read(ownerRepositoryProvider)
          .getPricePreview(
            bhId: bhId,
            capacity: _parsedCapacity(),
            hasWifi: _hasWifi,
            hasAc: _hasAc,
            hasBathroom: _hasBathroom,
            hasKitchen: _hasKitchen,
            hasParking: _hasParking,
          );
      if (!mounted || requestId != _previewRequestId) return;
      setState(() {
        _pricePreview = result;
        _isLoadingPreview = false;
      });
    } on ApiException catch (error) {
      if (!mounted || requestId != _previewRequestId) return;
      setState(() {
        _isLoadingPreview = false;
        _previewError = error.message;
      });
    } catch (_) {
      if (!mounted || requestId != _previewRequestId) return;
      setState(() {
        _isLoadingPreview = false;
        _previewError = 'Unable to compute AI price preview right now.';
      });
    }
  }

  void _adjustCapacity(int delta) {
    final next = (_parsedCapacity() + delta).clamp(1, 20);
    _capacityController.text = '$next';
    _clearFieldError('capacity');
    setState(() {});
  }

  void _applySuggestedPrice() {
    final preview = _pricePreview;
    if (preview == null) return;
    final rounded = preview.price.round();
    _priceController.text = '$rounded';
    _clearFieldError('price');
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primaryDark,
        content: Text('Applied AI suggested rent: ${formatPeso(rounded)}/mo'),
      ),
    );
  }

  Future<void> _pickPhoto() async {
    if (_isPickingPhoto) return;
    setState(() {
      _isPickingPhoto = true;
      _photoError = null;
    });

    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select Room Photo (JPG, PNG, GIF, WEBP up to 5MB)',
        type: FileType.custom,
        allowedExtensions: const <String>['jpg', 'jpeg', 'png', 'gif', 'webp'],
      );
      if (!mounted) return;
      if (picked == null) {
        setState(() => _isPickingPhoto = false);
        return;
      }

      final ext = (picked.extension ?? '').trim().toLowerCase();
      if (!_allowedExtensions.contains(ext)) {
        setState(() {
          _isPickingPhoto = false;
          _photoError = ext.isEmpty
              ? 'Selected file must have a valid image extension (JPG, JPEG, PNG, GIF, WEBP).'
              : 'Unsupported file type ".$ext". Allowed: JPG, JPEG, PNG, GIF, WEBP.';
        });
        return;
      }

      final reportedLength = picked.lengthSync() ?? await picked.length();
      if (reportedLength != null && reportedLength > _maxPhotoBytes) {
        setState(() {
          _isPickingPhoto = false;
          _photoError =
              'Image exceeds the 5 MB limit (${_formatBytes(reportedLength)}). Please choose a smaller photo.';
        });
        return;
      }

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.isEmpty) {
        setState(() {
          _isPickingPhoto = false;
          _photoError = 'Selected image file appears to be empty.';
        });
        return;
      }

      if (bytes.length > _maxPhotoBytes) {
        setState(() {
          _isPickingPhoto = false;
          _photoError =
              'Image exceeds the 5 MB limit (${_formatBytes(bytes.length)}). Please choose a smaller photo.';
        });
        return;
      }

      setState(() {
        _selectedPhotoBytes = bytes;
        _selectedPhotoName = picked.name;
        _removeExistingPhoto = false;
        _photoError = null;
        _isPickingPhoto = false;
      });
      _clearFieldError('photo');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isPickingPhoto = false;
        _photoError = 'Failed to read selected photo: $error';
      });
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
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

  Future<void> _submitForm() async {
    setState(() {
      _submitError = null;
      _fieldErrors = const <String, List<String>>{};
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final bhId = _activeBhId;
    if (bhId == null) {
      setState(() {
        _submitError = 'Cannot determine target boarding house for this room.';
      });
      return;
    }

    final price = double.parse(_priceController.text.trim());
    final capacity = int.parse(_capacityController.text.trim());

    final fields = <String, dynamic>{
      'room_number': _roomNumberController.text.trim(),
      'price': price,
      'capacity': capacity,
      'status': _status,
      'has_wifi': _hasWifi,
      'has_ac': _hasAc,
      'has_bathroom': _hasBathroom,
      'has_kitchen': _hasKitchen,
      'has_parking': _hasParking,
      'description': _descriptionController.text.trim(),
    };

    setState(() => _isSubmitting = true);

    try {
      final repo = ref.read(ownerRepositoryProvider);
      if (widget.isEditMode) {
        await repo.updateRoom(
          widget.roomId!,
          fields,
          photoBytes: _selectedPhotoBytes,
          photoName: _selectedPhotoName,
          removePhoto: _removeExistingPhoto && _selectedPhotoBytes == null,
        );
      } else {
        await repo.createRoom(
          bhId,
          fields,
          photoBytes: _selectedPhotoBytes,
          photoName: _selectedPhotoName,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.successDark,
          content: Text(
            widget.isEditMode
                ? 'Room #${_roomNumberController.text.trim()} updated successfully.'
                : 'Room #${_roomNumberController.text.trim()} created successfully.',
          ),
        ),
      );
      context.go('/owner/boarding-houses/$bhId/rooms');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _fieldErrors = error.fieldErrors;
        _submitError = error.message;
        final photoErr = error.firstErrorFor('photo');
        if (photoErr != null) {
          _photoError = photoErr;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Unable to save room: $error';
      });
    }
  }

  void _navigateBack() {
    if (_activeBhId != null) {
      context.go('/owner/boarding-houses/$_activeBhId/rooms');
    } else {
      context.go('/owner/boarding-houses');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingInitial) {
      return LoadingView(
        message: widget.isEditMode
            ? 'Loading room details...'
            : 'Preparing room editor...',
      );
    }

    if (_loadError != null) {
      return ErrorStateView(
        title: 'Unable to open room editor',
        error: _loadError,
        onRetry: _initializeForm,
      );
    }

    final compact = isMobile(context);
    final propertyContext = (_bhName != null && _bhName!.isNotEmpty)
        ? (_bhCity != null && _bhCity!.isNotEmpty
            ? '$_bhName • $_bhCity'
            : _bhName!)
        : 'Configure room identifier, monthly rent, capacity, and availability';

    final aiPreviewCard = _AiPricePreviewConsole(
      preview: _pricePreview,
      isLoading: _isLoadingPreview,
      error: _previewError,
      cityName: _bhCity,
      onRefresh: _fetchPricePreview,
      onApplyPrice: _applySuggestedPrice,
    );

    final mainFormColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Section 01: Room Specification
        Container(
          padding: EdgeInsets.all(compact ? 18 : 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _RoomFormSectionHeader(
                index: '01',
                title: 'Room Specification',
                subtitle: propertyContext,
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 20),

              // Room Number & Monthly Price
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 560;
                  final roomNumField = TextFormField(
                    controller: _roomNumberController,
                    maxLength: 20,
                    onChanged: (_) => _clearFieldError('room_number'),
                    decoration: InputDecoration(
                      labelText: 'Room Number *',
                      hintText: 'e.g., 101, A-2, Studio 1',
                      prefixIcon: const Icon(Icons.tag_rounded),
                      errorText: _serverError('room_number'),
                    ),
                    validator: (value) {
                      final trimmed = (value ?? '').trim();
                      if (trimmed.isEmpty) {
                        return 'Room number is required.';
                      }
                      if (trimmed.length > 20) {
                        return 'Max 20 characters.';
                      }
                      if (!_roomNumberRegex.hasMatch(trimmed)) {
                        return 'Use only letters, numbers, spaces, or hyphens.';
                      }
                      return null;
                    },
                  );

                  final priceField = TextFormField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    style: AppTypography.mono(
                      15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    onChanged: (_) => _clearFieldError('price'),
                    decoration: InputDecoration(
                      labelText: 'Monthly Price (₱) *',
                      hintText: 'e.g., 2500',
                      prefixText: '₱ ',
                      prefixStyle: AppTypography.mono(
                        15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                      helperText: 'Range: ₱100 – ₱999,999',
                      errorText: _serverError('price'),
                    ),
                    validator: (value) {
                      final trimmed = (value ?? '').trim();
                      if (trimmed.isEmpty) {
                        return 'Monthly price is required.';
                      }
                      final parsed = double.tryParse(trimmed);
                      if (parsed == null) {
                        return 'Enter a valid numeric amount.';
                      }
                      if (parsed < 100 || parsed > 999999) {
                        return 'Price must be between ₱100 and ₱999,999.';
                      }
                      return null;
                    },
                  );

                  if (stacked) {
                    return Column(
                      children: <Widget>[
                        roomNumField,
                        const SizedBox(height: 14),
                        priceField,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: roomNumField),
                      const SizedBox(width: 14),
                      Expanded(child: priceField),
                    ],
                  );
                },
              ),

              const SizedBox(height: 14),

              // Capacity + Status
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 560;
                  final capacityField = Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          controller: _capacityController,
                          keyboardType: TextInputType.number,
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          style: AppTypography.mono(
                            14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          onChanged: (_) {
                            _clearFieldError('capacity');
                            setState(() {});
                          },
                          decoration: InputDecoration(
                            labelText: 'Capacity (Persons) *',
                            hintText: '1–20',
                            prefixIcon: const Icon(
                              Icons.people_outline_rounded,
                            ),
                            errorText: _serverError('capacity'),
                          ),
                          validator: (value) {
                            final parsed = int.tryParse((value ?? '').trim());
                            if (parsed == null) {
                              return 'Enter capacity (1–20).';
                            }
                            if (parsed < 1 || parsed > 20) {
                              return 'Capacity must be 1 to 20.';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            IconButton.outlined(
                              tooltip: 'Decrease capacity',
                              onPressed: _parsedCapacity() <= 1
                                  ? null
                                  : () => _adjustCapacity(-1),
                              icon: const Icon(Icons.remove_rounded, size: 18),
                            ),
                            const SizedBox(width: 4),
                            IconButton.outlined(
                              tooltip: 'Increase capacity',
                              onPressed: _parsedCapacity() >= 20
                                  ? null
                                  : () => _adjustCapacity(1),
                              icon: const Icon(Icons.add_rounded, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );

                  final statusField = DropdownButtonFormField<String>(
                    key: ValueKey<String>('room_status_$_status'),
                    initialValue: _status,
                    decoration: InputDecoration(
                      labelText: 'Availability Status *',
                      prefixIcon: const Icon(Icons.event_available_rounded),
                      errorText: _serverError('status'),
                    ),
                    items: const <DropdownMenuItem<String>>[
                      DropdownMenuItem<String>(
                        value: 'available',
                        child: Text('Available'),
                      ),
                      DropdownMenuItem<String>(
                        value: 'occupied',
                        child: Text('Occupied'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _status = value);
                      _clearFieldError('status');
                    },
                  );

                  if (stacked) {
                    return Column(
                      children: <Widget>[
                        capacityField,
                        const SizedBox(height: 14),
                        statusField,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: capacityField),
                      const SizedBox(width: 14),
                      Expanded(child: statusField),
                    ],
                  );
                },
              ),

              const SizedBox(height: 18),

              // Room Description
              TextFormField(
                controller: _descriptionController,
                minLines: 3,
                maxLines: 5,
                maxLength: 2000,
                onChanged: (_) => _clearFieldError('description'),
                decoration: InputDecoration(
                  labelText: 'Room Description (Optional)',
                  hintText:
                      'Describe bed setup, cabinet, electric/water inclusions, or room rules...',
                  alignLabelWithHint: true,
                  errorText: _serverError('description'),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Section 02: Amenities & Photo
        Container(
          padding: EdgeInsets.all(compact ? 18 : 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const _RoomFormSectionHeader(
                index: '02',
                title: 'Amenities & Photo',
                subtitle:
                    'Toggle room amenities to live-update your AI tier & estimate, then attach an optional room photo.',
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 18),

              // Amenities sub-label
              Text(
                'INCLUDED AMENITIES',
                style: AppTypography.eyebrow(
                  color: AppColors.textMuted,
                  size: 10.5,
                ),
              ),
              const SizedBox(height: 10),

              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 10.0;
                  final cols = constraints.maxWidth >= 560 ? 2 : 1;
                  final tileWidth =
                      (constraints.maxWidth - spacing * (cols - 1)) / cols;

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: <Widget>[
                      SizedBox(
                        width: tileWidth,
                        child: _AmenityToggleCard(
                          icon: Icons.wifi_rounded,
                          title: 'WiFi Internet',
                          subtitle: 'Wireless internet access',
                          value: _hasWifi,
                          onChanged: (val) {
                            setState(() => _hasWifi = val);
                            _schedulePricePreview();
                          },
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        child: _AmenityToggleCard(
                          icon: Icons.ac_unit_rounded,
                          title: 'Air Conditioning',
                          subtitle: 'In-room AC unit',
                          value: _hasAc,
                          onChanged: (val) {
                            setState(() => _hasAc = val);
                            _schedulePricePreview();
                          },
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        child: _AmenityToggleCard(
                          icon: Icons.bathtub_outlined,
                          title: 'Private Bathroom',
                          subtitle: 'Dedicated CR / bath',
                          value: _hasBathroom,
                          onChanged: (val) {
                            setState(() => _hasBathroom = val);
                            _schedulePricePreview();
                          },
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        child: _AmenityToggleCard(
                          icon: Icons.kitchen_rounded,
                          title: 'Kitchen Access',
                          subtitle: 'Cooking & pantry area',
                          value: _hasKitchen,
                          onChanged: (val) {
                            setState(() => _hasKitchen = val);
                            _schedulePricePreview();
                          },
                        ),
                      ),
                      SizedBox(
                        width: tileWidth,
                        child: _AmenityToggleCard(
                          icon: Icons.local_parking_rounded,
                          title: 'Parking Space',
                          subtitle: 'Motorcycle / car parking',
                          value: _hasParking,
                          onChanged: (val) {
                            setState(() => _hasParking = val);
                            _schedulePricePreview();
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 22),
              const Divider(),
              const SizedBox(height: 18),

              // Room Photo Header
              Row(
                children: <Widget>[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryLight,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.photo_camera_outlined,
                      color: AppColors.secondary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Room Photo',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          'Optional • JPG, PNG, GIF, or WEBP up to 5 MB',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              _buildPhotoPreviewArea(),

              if (_photoError != null) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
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
                          _photoError!,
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
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 28,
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
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _isSubmitting ? null : _navigateBack,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Back to Rooms'),
                  ),
                ),
                const SizedBox(height: 10),

                if (_submitError != null) ...<Widget>[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.dangerLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.dangerDark,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _submitError!,
                            style: const TextStyle(
                              color: AppColors.dangerDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 1000;
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 7, child: mainFormColumn),
                          const SizedBox(width: 22),
                          Expanded(flex: 4, child: aiPreviewCard),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        aiPreviewCard,
                        const SizedBox(height: 20),
                        mainFormColumn,
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Submit / Cancel bar
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.end,
                  children: <Widget>[
                    OutlinedButton(
                      onPressed: _isSubmitting ? null : _navigateBack,
                      child: const Text('Cancel'),
                    ),
                    GradientButton(
                      label: widget.isEditMode ? 'Update Room' : 'Save Room',
                      icon: widget.isEditMode
                          ? Icons.save_rounded
                          : Icons.add_rounded,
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

  Widget _buildPhotoPreviewArea() {
    // Case 1: Newly picked photo bytes in memory (Web-safe!)
    if (_selectedPhotoBytes != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 230,
              child: Image.memory(
                _selectedPhotoBytes!,
                width: double.infinity,
                height: 230,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.successLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.35),
              ),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.successDark,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${_selectedPhotoName ?? 'photo.jpg'} (${_formatBytes(_selectedPhotoBytes!.length)})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.mono(
                          12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.successDark,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: _isPickingPhoto ? null : _pickPhoto,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                      label: const Text('Change'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedPhotoBytes = null;
                          _selectedPhotoName = null;
                        });
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.dangerDark,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 17),
                      label: const Text('Clear'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    // Case 2: Edit mode with existing photo
    if (widget.isEditMode &&
        _existingPhotoUrl != null &&
        _existingPhotoUrl!.trim().isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!_removeExistingPhoto)
            RoomPhotoImage(
              photoUrl: _existingPhotoUrl,
              width: double.infinity,
              height: 220,
              borderRadius: BorderRadius.circular(12),
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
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
                    Icons.delete_sweep_outlined,
                    color: AppColors.warningDark,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'The existing room photo will be removed when you click Update Room.',
                      style: TextStyle(
                        color: AppColors.warningDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: _isPickingPhoto ? null : _pickPhoto,
                icon: _isPickingPhoto
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_rounded, size: 18),
                label: const Text('Replace Photo'),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Switch(
                    value: _removeExistingPhoto,
                    onChanged: (val) =>
                        setState(() => _removeExistingPhoto = val),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Remove Photo',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
    }

    // Case 3: Empty upload dropzone
    return Material(
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _isPickingPhoto ? null : _pickPhoto,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderStrong, width: 1.2),
          ),
          child: Column(
            children: <Widget>[
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.22),
                  ),
                ),
                child: _isPickingPhoto
                    ? const Padding(
                        padding: EdgeInsets.all(13),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.primary,
                        ),
                      )
                    : const Icon(
                        Icons.cloud_upload_outlined,
                        size: 25,
                        color: AppColors.primary,
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                _isPickingPhoto
                    ? 'Opening file picker...'
                    : 'Click to upload a room photo',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Supports JPG, JPEG, PNG, GIF, WEBP • Maximum size 5 MB',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomFormSectionHeader extends StatelessWidget {
  const _RoomFormSectionHeader({
    required this.index,
    required this.title,
    required this.subtitle,
  });

  final String index;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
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
        Expanded(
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
    );
  }
}

class _AmenityToggleCard extends StatelessWidget {
  const _AmenityToggleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: value
          ? AppColors.primaryLight.withValues(alpha: 0.6)
          : AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: value ? AppColors.primary : AppColors.border,
              width: value ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: value ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(9),
                  border: value ? null : Border.all(color: AppColors.border),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: value ? Colors.white : AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flagship Architectural Intelligence Panel for live AI rent estimation.
class _AiPricePreviewConsole extends StatelessWidget {
  const _AiPricePreviewConsole({
    required this.preview,
    required this.isLoading,
    required this.error,
    required this.cityName,
    required this.onRefresh,
    required this.onApplyPrice,
  });

  final PricePreviewResult? preview;
  final bool isLoading;
  final String? error;
  final String? cityName;
  final VoidCallback onRefresh;
  final VoidCallback onApplyPrice;

  String _formatMethodLabel(PricePreviewResult result) {
    final method = result.method.trim().toLowerCase();
    switch (method) {
      case 'ml_tiered':
        return 'Tiered AI';
      case 'ml_legacy':
        return 'City AI';
      case 'tier_avg':
        return 'Tier Market Avg';
      case 'city_avg':
        return 'City Avg';
      case 'search_logs':
        return 'Seeker Demand Avg';
      case 'baseline':
        return 'Baseline Estimate';
    }

    final raw = '${result.mode} $method'.toLowerCase();
    if (raw.contains('tiered')) return 'Tiered AI';
    if (raw.contains('legacy') ||
        raw.contains('city_ai') ||
        raw.contains('city_ml')) {
      return 'City AI';
    }
    if (raw.contains('tier_market') || raw.contains('tier_avg')) {
      return 'Tier Market Avg';
    }
    if (raw.contains('search_log')) return 'Seeker Demand Avg';
    if (raw.contains('baseline')) return 'Baseline Estimate';
    if (raw.contains('city_avg') ||
        raw.contains('city_market') ||
        raw.contains('market') ||
        raw.contains('fallback')) {
      return 'City Avg';
    }
    if (result.method.trim().isNotEmpty) return result.method.trim();
    return 'City Avg';
  }

  ({String label, int percent, Color color, Color bg, Color fg})
      _formatConfidence(String raw) {
    final cleaned = raw.trim();
    final numeric = double.tryParse(cleaned.replaceAll('%', ''));
    if (numeric != null) {
      final pct = numeric.round().clamp(0, 100);
      if (pct >= 75) {
        return (
          label: 'High Confidence',
          percent: pct,
          color: AppColors.success,
          bg: AppColors.successLight,
          fg: AppColors.successDark,
        );
      }
      if (pct >= 45) {
        return (
          label: 'Medium Confidence',
          percent: pct,
          color: AppColors.warning,
          bg: AppColors.warningLight,
          fg: AppColors.warningDark,
        );
      }
      return (
        label: 'Low Confidence',
        percent: pct,
        color: AppColors.danger,
        bg: AppColors.dangerLight,
        fg: AppColors.dangerDark,
      );
    }

    switch (cleaned.toLowerCase()) {
      case 'high':
        return (
          label: 'High Confidence',
          percent: 88,
          color: AppColors.success,
          bg: AppColors.successLight,
          fg: AppColors.successDark,
        );
      case 'low':
        return (
          label: 'Low Confidence',
          percent: 32,
          color: AppColors.danger,
          bg: AppColors.dangerLight,
          fg: AppColors.dangerDark,
        );
      case 'medium':
      default:
        return (
          label: 'Medium Confidence',
          percent: 64,
          color: AppColors.warning,
          bg: AppColors.warningLight,
          fg: AppColors.warningDark,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    const ivoryText = AppColors.scaffoldBackground;
    final mutedSlate = AppColors.scaffoldBackground.withValues(alpha: 0.68);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderStrong),
        boxShadow: AppShadows.elevated,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Dark Obsidian-Pine Header Bar
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
              decoration: const BoxDecoration(
                color: AppColors.darkSurface,
                border: Border(
                  bottom: BorderSide(color: AppColors.darkSurfaceDeep),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      // Live status indicator
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: isLoading
                              ? AppColors.secondary
                              : AppColors.success,
                          shape: BoxShape.circle,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: (isLoading
                                      ? AppColors.secondary
                                      : AppColors.success)
                                  .withValues(alpha: 0.55),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'AI PRICE ESTIMATE',
                          style: AppTypography.mono(
                            11.5,
                            fontWeight: FontWeight.w700,
                            color: ivoryText,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      if (isLoading)
                        const Padding(
                          padding: EdgeInsets.all(6),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ivoryText,
                            ),
                          ),
                        )
                      else
                        IconButton(
                          tooltip: 'Recalculate AI price',
                          onPressed: onRefresh,
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.refresh_rounded,
                            size: 18,
                            color: ivoryText.withValues(alpha: 0.85),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        cityName != null && cityName!.isNotEmpty
                            ? 'Live market model • $cityName'
                            : 'Updates automatically with amenities',
                        style: TextStyle(
                          fontSize: 12,
                          color: mutedSlate,
                        ),
                      ),
                      if (preview != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.5,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.pineTint,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.psychology_outlined,
                                size: 13,
                                color: AppColors.secondary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _formatMethodLabel(preview!),
                                style: const TextStyle(
                                  color: ivoryText,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Warm Ivory #FCFBF8 Body
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (preview == null && isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Column(
                        children: <Widget>[
                          CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primary,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Analyzing local market & room tier...',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (error != null && preview == null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.36),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            error!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.warningDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton.icon(
                            onPressed: onRefresh,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Retry Preview'),
                          ),
                        ],
                      ),
                    )
                  else if (preview != null) ...<Widget>[
                    // Tier Badge + Amenity count readout
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        TierBadge(
                          tier: preview!.tier,
                          tierLabel: preview!.tierLabel,
                        ),
                        Text(
                          '${preview!.amenityCount} ${preview!.amenityCount == 1 ? 'amenity' : 'amenities'}',
                          style: AppTypography.mono(
                            11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Architectural Suggested Rent Panel
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            'SUGGESTED MONTHLY RENT',
                            style: AppTypography.eyebrow(
                              color: AppColors.textMuted,
                              size: 10.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text.rich(
                            TextSpan(
                              children: <InlineSpan>[
                                TextSpan(
                                  text: formatPeso(preview!.price),
                                  style: AppTypography.mono(
                                    32,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                    height: 1.1,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                TextSpan(
                                  text: ' /mo',
                                  style: AppTypography.mono(
                                    14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              'Range ${formatPeso(preview!.minPrice)} – ${formatPeso(preview!.maxPrice)}',
                              textAlign: TextAlign.center,
                              style: AppTypography.mono(
                                12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Crisp Confidence Meter Bar
                    Builder(
                      builder: (context) {
                        final conf = _formatConfidence(preview!.confidence);
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  Text(
                                    conf.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: conf.fg,
                                    ),
                                  ),
                                  Text(
                                    '${conf.percent}%',
                                    style: AppTypography.mono(
                                      12.5,
                                      fontWeight: FontWeight.w700,
                                      color: conf.fg,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: (conf.percent / 100.0).clamp(0.0, 1.0),
                                  minHeight: 6,
                                  backgroundColor: AppColors.border,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(conf.color),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Divider(),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: <Widget>[
                                  const Text(
                                    'Model Telemetry',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      '${preview!.samples} samples • Score ${preview!.qualityScore.toStringAsFixed(2)}',
                                      textAlign: TextAlign.right,
                                      style: AppTypography.mono(
                                        11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Apply Suggested Price Button
                    GradientButton(
                      label: 'Apply Suggested Price',
                      icon: Icons.check_rounded,
                      fullWidth: true,
                      height: 44,
                      onPressed: onApplyPrice,
                    ),

                    if (error != null) ...<Widget>[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.warningDark,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
