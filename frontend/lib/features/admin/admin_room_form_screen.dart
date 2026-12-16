import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import 'admin_repository.dart';

/// Admin form for creating or editing a room, organized into architectural
/// numbered sections (`01 Room Details`, `02 Amenities & Photo`), including
/// 5 amenity toggles and 100% web-safe image upload via `file_picker`.
class AdminRoomFormScreen extends ConsumerStatefulWidget {
  const AdminRoomFormScreen({
    super.key,
    this.boardingHouseId,
    this.roomId,
  });

  final int? boardingHouseId;
  final int? roomId;

  bool get isEditing => roomId != null;

  @override
  ConsumerState<AdminRoomFormScreen> createState() =>
      _AdminRoomFormScreenState();
}

class _AdminRoomFormScreenState extends ConsumerState<AdminRoomFormScreen> {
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

  BoardingHouseModel? _boardingHouse;
  List<BoardingHouseModel> _availableHouses = const <BoardingHouseModel>[];
  RoomModel? _existingRoom;

  int? _selectedBhId;
  String _status = 'available';
  bool _hasWifi = false;
  bool _hasAc = false;
  bool _hasBathroom = false;
  bool _hasKitchen = false;
  bool _hasParking = false;

  // Web-safe photo state
  Uint8List? _selectedPhotoBytes;
  String? _selectedPhotoName;
  String? _existingPhotoUrl;
  bool _removePhoto = false;
  String? _photoError;
  bool _isPickingPhoto = false;

  bool _isLoading = true;
  bool _isSaving = false;
  Object? _loadError;
  String? _submitError;
  Map<String, List<String>> _fieldErrors = const <String, List<String>>{};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void didUpdateWidget(covariant AdminRoomFormScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roomId != widget.roomId ||
        oldWidget.boardingHouseId != widget.boardingHouseId) {
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _roomNumberController.dispose();
    _priceController.dispose();
    _capacityController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
      _submitError = null;
      _photoError = null;
      _fieldErrors = const <String, List<String>>{};
      _selectedPhotoBytes = null;
      _selectedPhotoName = null;
      _removePhoto = false;
    });

    try {
      final repo = ref.read(adminRepositoryProvider);
      if (widget.isEditing) {
        final room = await repo.getRoom(widget.roomId!);
        BoardingHouseModel? bh;
        if (room.bhId > 0) {
          try {
            bh = await repo.getBoardingHouse(room.bhId);
          } catch (_) {
            bh = null;
          }
        }
        if (!mounted) return;
        _hydrateFromRoom(room: room, bh: bh);
      } else if (widget.boardingHouseId != null) {
        final bh = await repo.getBoardingHouse(widget.boardingHouseId!);
        if (!mounted) return;
        setState(() {
          _boardingHouse = bh;
          _selectedBhId = bh.id;
          _existingRoom = null;
          _existingPhotoUrl = null;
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
          _isLoading = false;
        });
      } else {
        final houses = await repo.getBoardingHouses();
        if (!mounted) return;
        setState(() {
          _availableHouses = houses;
          _boardingHouse = houses.length == 1 ? houses.first : null;
          _selectedBhId = houses.length == 1 ? houses.first.id : null;
          _existingRoom = null;
          _existingPhotoUrl = null;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  void _hydrateFromRoom({
    required RoomModel room,
    required BoardingHouseModel? bh,
  }) {
    _roomNumberController.text = room.roomNumber;
    _priceController.text = room.price == room.price.roundToDouble()
        ? room.price.toInt().toString()
        : room.price.toStringAsFixed(2);
    _capacityController.text = room.capacity.toString();
    _descriptionController.text = room.description ?? '';

    final normalizedStatus = room.status.trim().toLowerCase();

    setState(() {
      _existingRoom = room;
      _boardingHouse = bh;
      _selectedBhId = room.bhId;
      _status = normalizedStatus == 'occupied' ? 'occupied' : 'available';
      _hasWifi = room.hasWifi;
      _hasAc = room.hasAc;
      _hasBathroom = room.hasBathroom;
      _hasKitchen = room.hasKitchen;
      _hasParking = room.hasParking;
      _existingPhotoUrl = room.resolvedPhotoUrl;
      _removePhoto = false;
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

  int get _selectedAmenitiesCount =>
      (_hasWifi ? 1 : 0) +
      (_hasAc ? 1 : 0) +
      (_hasBathroom ? 1 : 0) +
      (_hasKitchen ? 1 : 0) +
      (_hasParking ? 1 : 0);

  String get _backRoute {
    final bhId = widget.boardingHouseId ?? _selectedBhId;
    if (bhId != null && bhId > 0) {
      return '/admin/boarding-houses/$bhId/rooms';
    }
    return '/admin/rooms';
  }

  Future<void> _pickPhoto() async {
    if (_isPickingPhoto) return;
    setState(() {
      _isPickingPhoto = true;
      _photoError = null;
    });

    try {
      final PlatformFile? picked = await FilePicker.pickFile(
        dialogTitle: 'Select Room Photo (JPG, PNG, GIF, WEBP up to 5MB)',
        type: FileType.custom,
        allowedExtensions: const <String>['jpg', 'jpeg', 'png', 'gif', 'webp'],
      );

      if (!mounted) return;
      if (picked == null) {
        setState(() => _isPickingPhoto = false);
        return;
      }

      String ext = (picked.extension ?? '').trim().toLowerCase();
      if (ext.isEmpty && picked.name.contains('.')) {
        ext = picked.name.split('.').last.trim().toLowerCase();
      }
      if (!_allowedExtensions.contains(ext)) {
        setState(() {
          _isPickingPhoto = false;
          _photoError = ext.isEmpty
              ? 'Selected file must have a valid image extension (JPG, JPEG, PNG, GIF, WEBP).'
              : 'Unsupported file type ".$ext". Allowed: JPG, JPEG, PNG, GIF, WEBP.';
        });
        return;
      }

      int? reportedLength;
      try {
        reportedLength = picked.lengthSync() ?? await picked.length();
      } catch (_) {
        reportedLength = null;
      }
      if (!mounted) return;
      if (reportedLength != null && reportedLength > _maxPhotoBytes) {
        final sizeBytes = reportedLength;
        setState(() {
          _isPickingPhoto = false;
          _photoError =
              'Photo exceeds the 5 MB upload limit (${_formatBytes(sizeBytes)}).';
        });
        return;
      }

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.isEmpty) {
        setState(() {
          _isPickingPhoto = false;
          _photoError = 'Selected image file is empty. Please choose another.';
        });
        return;
      }

      if (bytes.lengthInBytes > _maxPhotoBytes) {
        setState(() {
          _isPickingPhoto = false;
          _photoError =
              'Photo exceeds the 5 MB upload limit (${_formatBytes(bytes.lengthInBytes)}).';
        });
        return;
      }

      setState(() {
        _selectedPhotoBytes = bytes;
        _selectedPhotoName = picked.name;
        _removePhoto = false;
        _photoError = null;
        _isPickingPhoto = false;
      });
      _clearFieldError('photo');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isPickingPhoto = false;
        _photoError = 'Could not read image file: $error';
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

  Future<void> _submit() async {
    setState(() {
      _submitError = null;
      _photoError = null;
      _fieldErrors = const <String, List<String>>{};
    });

    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final targetBhId = widget.boardingHouseId ?? _selectedBhId;
    if (!widget.isEditing && (targetBhId == null || targetBhId <= 0)) {
      setState(() {
        _submitError = 'Please select a boarding house for this room.';
      });
      return;
    }

    final price = double.tryParse(_priceController.text.trim());
    final capacity = int.tryParse(_capacityController.text.trim());
    if (price == null ||
        price < 100 ||
        price > 999999 ||
        capacity == null ||
        capacity < 1 ||
        capacity > 20) {
      return;
    }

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

    setState(() => _isSaving = true);

    try {
      final repo = ref.read(adminRepositoryProvider);
      if (widget.isEditing) {
        await repo.updateRoom(
          widget.roomId!,
          fields,
          photoBytes: _selectedPhotoBytes,
          photoName: _selectedPhotoName,
          removePhoto: _removePhoto && _selectedPhotoBytes == null,
        );
      } else {
        await repo.createRoom(
          targetBhId!,
          fields,
          photoBytes: _selectedPhotoBytes,
          photoName: _selectedPhotoName,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Room updated and AI tier re-classified.'
                : 'Room created successfully.',
          ),
          backgroundColor: AppColors.successDark,
        ),
      );
      context.go(_backRoute);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _submitError = error.detailedMessage;
        _fieldErrors = error.fieldErrors;
        _photoError = error.firstErrorFor('photo');
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _submitError = 'Failed to save room: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return LoadingView(
        message: widget.isEditing
            ? 'Loading room details...'
            : 'Preparing room form...',
      );
    }

    if (_loadError != null) {
      return ErrorStateView(
        title: 'Unable to load room form',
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
                          onPressed: () => context.go(_backRoute),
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
                                    ? 'UNIT CONFIGURATION'
                                    : 'NEW ROOM LISTING',
                                style: AppTypography.eyebrow(),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.isEditing
                                    ? 'Edit Room ${_existingRoom?.roomNumber ?? ''}'
                                    : 'Add New Room',
                                style: AppTypography.display(
                                  mobile ? 21 : 24,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (_boardingHouse != null)
                                Text(
                                  '${_boardingHouse!.name} • ${_boardingHouse!.city}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                )
                              else if (_existingRoom?.bhName != null)
                                Text(
                                  '${_existingRoom!.bhName!}'
                                  '${_existingRoom!.bhCity != null ? ' • ${_existingRoom!.bhCity}' : ''}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (widget.isEditing && _existingRoom != null)
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          RoomStatusBadge(status: _existingRoom!.status),
                          TierBadge(
                            tier: _existingRoom!.tier,
                            tierLabel: _existingRoom!.tierLabel,
                          ),
                        ],
                      ),
                  ],
                ),

                if (_submitError != null) ...<Widget>[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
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
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _submitError!,
                            style: const TextStyle(
                              color: AppColors.dangerDark,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 22),

                // Two-column sectioned architectural cards (01 Room Details, 02 Amenities & Photo)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 960;
                    final detailsCard = _buildRoomDetailsCard(context);
                    final amenitiesPhotoCard =
                        _buildAmenitiesAndPhotoCard(context);

                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(flex: 6, child: detailsCard),
                          const SizedBox(width: 20),
                          Expanded(flex: 6, child: amenitiesPhotoCard),
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        detailsCard,
                        const SizedBox(height: 20),
                        amenitiesPhotoCard,
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Action Footer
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 16,
                            color: AppColors.secondary,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.isEditing
                                  ? 'Saving automatically re-classifies this room\'s AI tier.'
                                  : 'AI tier classification runs automatically on creation.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          OutlinedButton(
                            onPressed: _isSaving
                                ? null
                                : () => context.go(_backRoute),
                            child: const Text('Cancel'),
                          ),
                          GradientButton(
                            label: widget.isEditing
                                ? 'Save Room Changes'
                                : 'Create Room',
                            icon: widget.isEditing
                                ? Icons.save_outlined
                                : Icons.add_rounded,
                            isLoading: _isSaving,
                            onPressed: _submit,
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

  Widget _buildRoomDetailsCard(BuildContext context) {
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
          const _RoomSectionHeader(
            index: '01',
            title: 'Room Details',
            subtitle:
                'Configure unit identifier, monthly rate, occupancy capacity, and listing notes.',
            accentColor: AppColors.primary,
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 20),

          // Fallback Boarding House picker if opened without bhId on create
          if (!widget.isEditing && widget.boardingHouseId == null) ...<Widget>[
            DropdownButtonFormField<int>(
              key: ValueKey<String>(
                'bh_select_${_selectedBhId}_${_availableHouses.length}',
              ),
              initialValue: _selectedBhId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Boarding House *',
                prefixIcon: Icon(Icons.home_work_outlined),
              ),
              items: _availableHouses
                  .map(
                    (bh) => DropdownMenuItem<int>(
                      value: bh.id,
                      child: Text(
                        '${bh.name} (${bh.city})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              validator: (v) =>
                  v == null ? 'Please select a boarding house.' : null,
              onChanged: (v) {
                setState(() {
                  _selectedBhId = v;
                  _boardingHouse = _availableHouses
                      .where((bh) => bh.id == v)
                      .firstOrNull;
                });
                _clearFieldError('bh_id');
              },
            ),
            const SizedBox(height: 16),
          ],

          // Room Number & Monthly Price
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 460;
              final roomNumField = TextFormField(
                controller: _roomNumberController,
                maxLength: 20,
                onChanged: (_) => _clearFieldError('room_number'),
                decoration: InputDecoration(
                  labelText: 'Room Number *',
                  hintText: 'e.g., 101, 2A, Suite 3',
                  prefixIcon: const Icon(Icons.tag_rounded),
                  errorText: _serverError('room_number'),
                  counterText: '',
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
                onChanged: (_) => _clearFieldError('price'),
                decoration: InputDecoration(
                  labelText: 'Monthly Price (₱) *',
                  hintText: 'e.g., 2500',
                  prefixText: '₱ ',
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

              if (sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: roomNumField),
                    const SizedBox(width: 14),
                    Expanded(child: priceField),
                  ],
                );
              }
              return Column(
                children: <Widget>[
                  roomNumField,
                  const SizedBox(height: 14),
                  priceField,
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Capacity & Status
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 460;
              final capacityField = TextFormField(
                controller: _capacityController,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                onChanged: (_) => _clearFieldError('capacity'),
                decoration: InputDecoration(
                  labelText: 'Capacity (Persons) *',
                  hintText: '1–20',
                  prefixIcon: const Icon(Icons.people_outline_rounded),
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
              );

              final statusField = DropdownButtonFormField<String>(
                key: ValueKey<String>('room_status_$_status'),
                initialValue: _status,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Room Status *',
                  prefixIcon: Icon(
                    Icons.circle,
                    size: 12,
                    color: _status == 'available'
                        ? AppColors.success
                        : AppColors.danger,
                  ),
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
                  if (value != null) {
                    setState(() => _status = value);
                    _clearFieldError('status');
                  }
                },
              );

              if (sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: capacityField),
                    const SizedBox(width: 14),
                    Expanded(child: statusField),
                  ],
                );
              }
              return Column(
                children: <Widget>[
                  capacityField,
                  const SizedBox(height: 14),
                  statusField,
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Description
          TextFormField(
            controller: _descriptionController,
            maxLines: 5,
            maxLength: 2000,
            onChanged: (_) => _clearFieldError('description'),
            decoration: InputDecoration(
              labelText: 'Room Description (Optional)',
              hintText:
                  'Describe bed type, inclusions (water/electricity), floor level, or special notes...',
              alignLabelWithHint: true,
              errorText: _serverError('description'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmenitiesAndPhotoCard(BuildContext context) {
    final hasNewPhoto = _selectedPhotoBytes != null;
    final hasExistingPhoto =
        _existingPhotoUrl != null && _existingPhotoUrl!.isNotEmpty;
    final showingExisting = !hasNewPhoto && hasExistingPhoto && !_removePhoto;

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
          _RoomSectionHeader(
            index: '02',
            title: 'Amenities & Photo',
            subtitle:
                'Select included features (used by AI tiering) and upload a room image.',
            accentColor: AppColors.secondary,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.22),
                ),
              ),
              child: Text(
                '$_selectedAmenitiesCount / 5',
                style: AppTypography.mono(
                  11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 18),

          // 5 Amenities Toggle Section
          Text(
            'INCLUDED AMENITIES',
            style: AppTypography.eyebrow(
              color: AppColors.textMuted,
              size: 10.5,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _AmenityToggleCard(
                icon: Icons.wifi_rounded,
                label: 'WiFi Internet',
                selected: _hasWifi,
                onTap: () => setState(() => _hasWifi = !_hasWifi),
              ),
              _AmenityToggleCard(
                icon: Icons.ac_unit_rounded,
                label: 'Air Conditioning',
                selected: _hasAc,
                onTap: () => setState(() => _hasAc = !_hasAc),
              ),
              _AmenityToggleCard(
                icon: Icons.bathtub_outlined,
                label: 'Private Bathroom',
                selected: _hasBathroom,
                onTap: () => setState(() => _hasBathroom = !_hasBathroom),
              ),
              _AmenityToggleCard(
                icon: Icons.kitchen_rounded,
                label: 'Kitchen Access',
                selected: _hasKitchen,
                onTap: () => setState(() => _hasKitchen = !_hasKitchen),
              ),
              _AmenityToggleCard(
                icon: Icons.local_parking_rounded,
                label: 'Parking Space',
                selected: _hasParking,
                onTap: () => setState(() => _hasParking = !_hasParking),
              ),
            ],
          ),

          const SizedBox(height: 22),
          const Divider(height: 1),
          const SizedBox(height: 18),

          // Photo Section Header
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                'ROOM PHOTO (OPTIONAL)',
                style: AppTypography.eyebrow(
                  color: AppColors.textMuted,
                  size: 10.5,
                ),
              ),
              Text(
                'JPG, PNG, GIF, WEBP · MAX 5 MB',
                style: AppTypography.mono(
                  10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Preview Container
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 225,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _photoError != null
                      ? AppColors.danger
                      : AppColors.border,
                ),
              ),
              child: hasNewPhoto
                  ? Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        Image.memory(
                          _selectedPhotoBytes!,
                          fit: BoxFit.cover,
                        ),
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successDark.withValues(
                                alpha: 0.92,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'New Photo Ready',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : showingExisting
                      ? Stack(
                          fit: StackFit.expand,
                          children: <Widget>[
                            RoomPhotoImage(
                              photoUrl: _existingPhotoUrl,
                              height: 225,
                              borderRadius: BorderRadius.zero,
                            ),
                            Positioned(
                              top: 10,
                              left: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.darkSurface.withValues(
                                    alpha: 0.88,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Current Saved Photo',
                                  style: TextStyle(
                                    color: AppColors.scaffoldBackground,
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : InkWell(
                          onTap: _isPickingPhoto ? null : _pickPhoto,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.cloud_upload_outlined,
                                      size: 25,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _removePhoto
                                        ? 'Photo marked for removal'
                                        : 'Click to choose a room photo',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Clear, well-lit room photos boost seeker clicks',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 12,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
            ),
          ),

          if (hasNewPhoto) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.image_outlined,
                    size: 16,
                    color: AppColors.successDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_selectedPhotoName ?? 'photo.jpg'} (${_formatBytes(_selectedPhotoBytes!.lengthInBytes)})',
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
            ),
          ],

          if (_removePhoto && !hasNewPhoto && hasExistingPhoto) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppColors.warningDark,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Existing photo will be removed when saved.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.warningDark,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _removePhoto = false),
                    child: const Text('Undo'),
                  ),
                ],
              ),
            ),
          ],

          if (_photoError != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _photoError!,
              style: const TextStyle(
                color: AppColors.dangerDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Photo action buttons
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: _isPickingPhoto ? null : _pickPhoto,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.45),
                  ),
                  backgroundColor: AppColors.primaryLight.withValues(
                    alpha: 0.45,
                  ),
                ),
                icon: _isPickingPhoto
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Icon(Icons.upload_file_rounded, size: 17),
                label: Text(
                  hasNewPhoto || showingExisting
                      ? 'Change Photo'
                      : 'Select Photo',
                ),
              ),
              if (hasNewPhoto)
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _selectedPhotoBytes = null;
                      _selectedPhotoName = null;
                      _photoError = null;
                    });
                  },
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Clear Selection'),
                ),
              if (widget.isEditing &&
                  hasExistingPhoto &&
                  !hasNewPhoto &&
                  !_removePhoto)
                OutlinedButton.icon(
                  onPressed: () => setState(() => _removePhoto = true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dangerDark,
                    side: BorderSide(
                      color: AppColors.danger.withValues(alpha: 0.4),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Remove Photo'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoomSectionHeader extends StatelessWidget {
  const _RoomSectionHeader({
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
    return Row(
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
        Expanded(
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
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 10),
          trailing!,
        ],
      ],
    );
  }
}

class _AmenityToggleCard extends StatelessWidget {
  const _AmenityToggleCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 17,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.8,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.primaryDark
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 16,
                color: selected ? AppColors.primary : AppColors.borderStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
