import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/models/search_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/widgets.dart';
import 'public_repository.dart';

/// Public landing screen designed in the Architectural Editorial Proptech
/// aesthetic: asymmetric split editorial hero with blueprint grid texture,
/// verified inventory strip, elevated AI Room Finder Console, numbered
/// editorial showcase cards, and an obsidian-pine footer.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  double _maxBudget = 5000;
  String? _selectedCity;
  bool _wifi = false;
  bool _ac = false;
  bool _bathroom = false;
  bool _kitchen = false;
  bool _parking = false;

  void _submitSearch(List<String> availableCities) {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final city = (_selectedCity ?? '').trim();
    if (city.isEmpty) return;

    final filters = SearchFilters(
      city: city,
      maxBudget: _maxBudget.round(),
      wifi: _wifi,
      ac: _ac,
      bathroom: _bathroom,
      kitchen: _kitchen,
      parking: _parking,
      page: 1,
    );

    context.go(buildSearchRoute(filters));
  }

  List<String> _resolveCities(CitiesResponse? response) {
    final raw = (response != null && response.cities.isNotEmpty)
        ? response.cities
        : AppConfig.knownCities;
    final seen = <String>{};
    final result = <String>[];
    for (final city in raw) {
      final trimmed = city.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        result.add(trimmed);
      }
    }
    return result.isEmpty ? List<String>.from(AppConfig.knownCities) : result;
  }

  Map<String, CityStat> _statsByCity(CitiesResponse? response) {
    if (response == null) return const <String, CityStat>{};
    return <String, CityStat>{
      for (final stat in response.cityStats) stat.city: stat,
    };
  }

  int get _selectedAmenityCount =>
      (_wifi ? 1 : 0) +
      (_ac ? 1 : 0) +
      (_bathroom ? 1 : 0) +
      (_kitchen ? 1 : 0) +
      (_parking ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    final citiesAsync = ref.watch(publicCitiesProvider);
    final citiesResponse = switch (citiesAsync) {
      AsyncData(:final value) => value,
      _ => null,
    };
    final cities = _resolveCities(citiesResponse);
    final cityStats = _statsByCity(citiesResponse);

    // Keep selected city valid if remote city options refresh.
    final effectiveSelectedCity =
        (_selectedCity != null && cities.contains(_selectedCity))
            ? _selectedCity
            : null;

    final totalAvailableRooms = citiesResponse?.cityStats.fold<int>(
          0,
          (sum, item) => sum + item.availableRoomCount,
        ) ??
        0;
    final totalBoardingHouses = citiesResponse?.cityStats.fold<int>(
          0,
          (sum, item) => sum + item.boardingHouseCount,
        ) ??
        0;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: BrandNavbar(
        currentPath: '/',
        onNavigate: (route) => context.go(route),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isDesktopHero = width >= 960;
          final mobile = isMobileWidth(width);

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Asymmetric Split Architectural Editorial Hero
                _ArchitecturalHeroBand(
                  width: width,
                  isDesktopHero: isDesktopHero,
                  mobile: mobile,
                  citiesCount: cities.length,
                  boardingHousesCount: totalBoardingHouses,
                  availableRoomsCount: totalAvailableRooms,
                  isLoadingStats: citiesAsync.isLoading,
                  onNavigate: (route) => context.go(route),
                  consoleCard: _buildRoomFinderConsole(
                    context,
                    mobile: mobile,
                    cities: cities,
                    selectedCity: effectiveSelectedCity,
                    cityStats: cityStats,
                    isLoadingCities: citiesAsync.isLoading,
                  ),
                ),

                // Hairline section separator
                const Divider(color: AppColors.border, height: 1, thickness: 1),

                // Editorial Process & Features Band
                Container(
                  color: AppColors.surfaceElevated,
                  padding: EdgeInsets.symmetric(
                    vertical: mobile ? 48 : 76,
                    horizontal: mobile ? 16 : 28,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1240),
                      child: _EditorialFeaturesSection(width: width),
                    ),
                  ),
                ),

                // Deep Obsidian-Pine Architectural Footer
                _ArchitecturalFooter(
                  mobile: mobile,
                  onNavigate: (route) => context.go(route),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRoomFinderConsole(
    BuildContext context, {
    required bool mobile,
    required List<String> cities,
    required String? selectedCity,
    required Map<String, CityStat> cityStats,
    required bool isLoadingCities,
  }) {
    final theme = Theme.of(context);
    final amenityCount = _selectedAmenityCount;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.elevated,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Console Header Bar
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: mobile ? 18 : 24,
              vertical: 16,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surfaceElevated,
              border: Border(
                bottom: BorderSide(color: AppColors.divider),
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppColors.primaryDark),
                  ),
                  child: const Icon(
                    Icons.tune_rounded,
                    color: AppColors.scaffoldBackground,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'AI ROOM FINDER',
                        style: AppTypography.mono(
                          10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondaryDark,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Smart Room Search',
                        style: AppTypography.display(
                          19,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: amenityCount > 0
                        ? AppColors.primaryLight
                        : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: amenityCount > 0
                          ? AppColors.primary.withValues(alpha: 0.3)
                          : AppColors.border,
                    ),
                  ),
                  child: Text(
                    amenityCount == 0
                        ? '0 FILTERS'
                        : '$amenityCount ${amenityCount == 1 ? 'AMENITY' : 'AMENITIES'}',
                    style: AppTypography.mono(
                      10.5,
                      fontWeight: FontWeight.w700,
                      color: amenityCount > 0
                          ? AppColors.primary
                          : AppColors.textMuted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Console Form Body
          Padding(
            padding: EdgeInsets.all(mobile ? 18 : 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildCityField(
                    context,
                    cities: cities,
                    selectedCity: selectedCity,
                    cityStats: cityStats,
                    isLoadingCities: isLoadingCities,
                  ),
                  const SizedBox(height: 18),
                  _buildBudgetSection(context),
                  const SizedBox(height: 18),

                  // Preferred Amenities
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: <Widget>[
                        Text(
                          'Preferred Amenities',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          amenityCount == 0
                              ? 'Optional'
                              : '$amenityCount selected',
                          style: AppTypography.mono(
                            11,
                            fontWeight: FontWeight.w600,
                            color: amenityCount > 0
                                ? AppColors.primary
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _AmenityToggleChip(
                        label: 'WiFi',
                        icon: Icons.wifi_rounded,
                        selected: _wifi,
                        onChanged: (v) => setState(() => _wifi = v),
                      ),
                      _AmenityToggleChip(
                        label: 'AC',
                        icon: Icons.ac_unit_rounded,
                        selected: _ac,
                        onChanged: (v) => setState(() => _ac = v),
                      ),
                      _AmenityToggleChip(
                        label: 'Bathroom',
                        icon: Icons.bathtub_outlined,
                        selected: _bathroom,
                        onChanged: (v) => setState(() => _bathroom = v),
                      ),
                      _AmenityToggleChip(
                        label: 'Kitchen',
                        icon: Icons.kitchen_rounded,
                        selected: _kitchen,
                        onChanged: (v) => setState(() => _kitchen = v),
                      ),
                      _AmenityToggleChip(
                        label: 'Parking',
                        icon: Icons.local_parking_rounded,
                        selected: _parking,
                        onChanged: (v) => setState(() => _parking = v),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // Primary Deep Pine Search CTA
                  GradientButton(
                    label: 'Find My Room',
                    icon: Icons.search_rounded,
                    fullWidth: true,
                    height: 50,
                    borderRadius: 10,
                    onPressed: () => _submitSearch(cities),
                  ),

                  const SizedBox(height: 10),

                  // Clean Outlined Map Action
                  SizedBox(
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: () => context.go('/map'),
                      icon: const Icon(
                        Icons.map_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      label: const Text('Browse All on Map'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceElevated,
                        side: const BorderSide(color: AppColors.borderStrong),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCityField(
    BuildContext context, {
    required List<String> cities,
    required String? selectedCity,
    required Map<String, CityStat> cityStats,
    required bool isLoadingCities,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              'Select City',
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Text(
              ' *',
              style: TextStyle(
                color: AppColors.secondaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (isLoadingCities) ...<Widget>[
              const SizedBox(width: 8),
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          key: ValueKey<String>(
            'city_dropdown_${cities.join('|')}_${selectedCity ?? ''}',
          ),
          initialValue: selectedCity,
          isExpanded: true,
          hint: const Text('Choose a city or municipality'),
          decoration: const InputDecoration(
            prefixIcon: Icon(
              Icons.location_on_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please select a city to search rooms.';
            }
            return null;
          },
          items: cities.map((city) {
            final stat = cityStats[city];
            final roomLabel = stat != null && stat.availableRoomCount > 0
                ? ' (${stat.availableRoomCount} avail.)'
                : '';
            return DropdownMenuItem<String>(
              value: city,
              child: Text(
                '$city$roomLabel',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedCity = value;
            });
          },
        ),
      ],
    );
  }

  Widget _buildBudgetSection(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                Text(
                  'Maximum Monthly Budget',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: formatPeso(_maxBudget),
                        style: AppTypography.mono(
                          21,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      TextSpan(
                        text: ' /mo',
                        style: AppTypography.mono(
                          11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.border,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: 0.14),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              value: _maxBudget,
              min: 1000,
              max: 20000,
              divisions: 38,
              label: formatPeso(_maxBudget),
              onChanged: (value) {
                final stepped = (value / 500).round() * 500.0;
                setState(() {
                  _maxBudget = stepped.clamp(1000.0, 20000.0);
                });
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '₱1,000',
                style: AppTypography.mono(
                  11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                'STEP ₱500',
                style: AppTypography.mono(
                  10.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  letterSpacing: 0.4,
                ),
              ),
              Text(
                '₱20,000',
                style: AppTypography.mono(
                  11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ArchitecturalHeroBand extends StatelessWidget {
  const _ArchitecturalHeroBand({
    required this.width,
    required this.isDesktopHero,
    required this.mobile,
    required this.citiesCount,
    required this.boardingHousesCount,
    required this.availableRoomsCount,
    required this.isLoadingStats,
    required this.onNavigate,
    required this.consoleCard,
  });

  final double width;
  final bool isDesktopHero;
  final bool mobile;
  final int citiesCount;
  final int boardingHousesCount;
  final int availableRoomsCount;
  final bool isLoadingStats;
  final ValueChanged<String> onNavigate;
  final Widget consoleCard;

  @override
  Widget build(BuildContext context) {
    final headlineSize = mobile ? 34.0 : (isDesktopHero ? 46.0 : 40.0);

    final editorialColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Uppercase terracotta eyebrow with crisp 20px accent bar
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 20,
              height: 2,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'AI-POWERED PROPERTY INTELLIGENCE',
                style: AppTypography.eyebrow(
                  color: AppColors.secondaryDark,
                  size: mobile ? 10.5 : 11.5,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: mobile ? 14 : 20),

        // Fraunces Editorial Serif Headline
        Text(
          'Find Your Perfect Boarding House',
          style: AppTypography.display(
            headlineSize,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            height: 1.08,
            letterSpacing: mobile ? -0.75 : -1.1,
          ),
        ),
        const SizedBox(height: 18),

        // Architectural Lead Copy
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 530),
          child: const Text(
            'Match your monthly budget, preferred municipality, and essential amenities with verified boarding houses ranked by transparent AI market intelligence.',
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
        ),
        SizedBox(height: mobile ? 24 : 34),

        // Verified Inventory Metric Strip
        _VerifiedInventoryStrip(
          mobile: mobile,
          citiesCount: citiesCount,
          boardingHousesCount: boardingHousesCount,
          availableRoomsCount: availableRoomsCount,
          isLoading: isLoadingStats,
        ),
        SizedBox(height: mobile ? 22 : 30),

        // Secondary Editorial Link Row
        Wrap(
          spacing: 18,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            _EditorialActionLink(
              icon: Icons.explore_outlined,
              label: 'Explore Live Map',
              primary: true,
              onTap: () => onNavigate('/map'),
            ),
            if (!mobile)
              Container(
                width: 1,
                height: 18,
                color: AppColors.borderStrong,
              ),
            _EditorialActionLink(
              icon: Icons.add_home_work_outlined,
              label: 'List Your Property',
              primary: false,
              onTap: () => onNavigate('/register'),
            ),
          ],
        ),
      ],
    );

    return ClipRect(
      child: Stack(
        children: <Widget>[
          // Warm alabaster base + subtle warm top-right radial wash
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.scaffoldBackground,
                gradient: RadialGradient(
                  center: const Alignment(0.88, -0.85),
                  radius: 1.15,
                  colors: <Color>[
                    AppColors.secondary.withValues(alpha: 0.085),
                    AppColors.primaryLight.withValues(alpha: 0.25),
                    AppColors.scaffoldBackground,
                  ],
                  stops: const <double>[0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          // Subtle 1px Architectural Blueprint Grid Painter
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _BlueprintGridPainter(),
              ),
            ),
          ),
          // Main Hero Content
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  mobile ? 16 : 28,
                  isDesktopHero ? 56 : (mobile ? 28 : 42),
                  mobile ? 16 : 28,
                  isDesktopHero ? 68 : (mobile ? 38 : 52),
                ),
                child: isDesktopHero
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            flex: 6,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: editorialColumn,
                            ),
                          ),
                          const SizedBox(width: 48),
                          Expanded(
                            flex: 5,
                            child: consoleCard,
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          editorialColumn,
                          SizedBox(height: mobile ? 26 : 34),
                          consoleCard,
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedInventoryStrip extends StatelessWidget {
  const _VerifiedInventoryStrip({
    required this.mobile,
    required this.citiesCount,
    required this.boardingHousesCount,
    required this.availableRoomsCount,
    required this.isLoading,
  });

  final bool mobile;
  final int citiesCount;
  final int boardingHousesCount;
  final int availableRoomsCount;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final propertiesValue = isLoading && boardingHousesCount == 0
        ? '—'
        : '$boardingHousesCount';
    final roomsValue = isLoading && availableRoomsCount == 0
        ? '—'
        : '$availableRoomsCount';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 14 : 18,
        vertical: mobile ? 14 : 16,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: <Widget>[
            Expanded(
              child: _InventoryStatCell(
                value: '$citiesCount',
                label: 'CITIES',
                compact: mobile,
              ),
            ),
            Container(
              width: 1,
              color: AppColors.border,
              margin: EdgeInsets.symmetric(horizontal: mobile ? 10 : 16),
            ),
            Expanded(
              child: _InventoryStatCell(
                value: propertiesValue,
                label: 'PROPERTIES',
                compact: mobile,
              ),
            ),
            Container(
              width: 1,
              color: AppColors.border,
              margin: EdgeInsets.symmetric(horizontal: mobile ? 10 : 16),
            ),
            Expanded(
              child: _InventoryStatCell(
                value: roomsValue,
                label: 'AVAILABLE ROOMS',
                compact: mobile,
                accentValue: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryStatCell extends StatelessWidget {
  const _InventoryStatCell({
    required this.value,
    required this.label,
    required this.compact,
    this.accentValue = false,
  });

  final String value;
  final String label;
  final bool compact;
  final bool accentValue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          value,
          style: AppTypography.mono(
            compact ? 21 : 25,
            fontWeight: FontWeight.w700,
            color: accentValue ? AppColors.secondary : AppColors.primary,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: AppTypography.bodyFamily,
            fontSize: compact ? 9.5 : 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _EditorialActionLink extends StatefulWidget {
  const _EditorialActionLink({
    required this.icon,
    required this.label,
    required this.primary,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  State<_EditorialActionLink> createState() => _EditorialActionLinkState();
}

class _EditorialActionLinkState extends State<_EditorialActionLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.primary
        ? (_hovered ? AppColors.primaryDark : AppColors.primary)
        : (_hovered ? AppColors.secondaryDark : AppColors.textSecondary);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: _hovered
                    ? (widget.primary ? AppColors.primary : AppColors.secondary)
                    : AppColors.borderStrong,
                width: 1.3,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(widget.icon, size: 17, color: color),
              const SizedBox(width: 7),
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              const SizedBox(width: 5),
              AnimatedSlide(
                duration: const Duration(milliseconds: 160),
                offset: _hovered ? const Offset(0.18, 0) : Offset.zero,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlueprintGridPainter extends CustomPainter {
  const _BlueprintGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF8B7E6A).withValues(alpha: 0.065)
      ..strokeWidth = 1.0;

    const double spacing = 44.0;

    for (double x = 0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Subtle terracotta architectural registration marks at sparse intersections
    final tickPaint = Paint()
      ..color = AppColors.secondary.withValues(alpha: 0.14)
      ..strokeWidth = 1.0;

    const double majorStep = spacing * 4;
    for (double x = majorStep; x < size.width; x += majorStep) {
      for (double y = majorStep; y < size.height; y += majorStep) {
        canvas.drawLine(Offset(x - 4, y), Offset(x + 4, y), tickPaint);
        canvas.drawLine(Offset(x, y - 4), Offset(x, y + 4), tickPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AmenityToggleChip extends StatefulWidget {
  const _AmenityToggleChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  State<_AmenityToggleChip> createState() => _AmenityToggleChipState();
}

class _AmenityToggleChipState extends State<_AmenityToggleChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => widget.onChanged(!selected),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primaryLight
                  : (_hovered ? AppColors.surfaceElevated : AppColors.surface),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? AppColors.primary
                    : (_hovered ? AppColors.borderStrong : AppColors.border),
                width: selected ? 1.4 : 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  widget.icon,
                  size: 16,
                  color: selected ? AppColors.primary : AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontFamily: AppTypography.bodyFamily,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.textPrimary,
                  ),
                ),
                if (selected) ...<Widget>[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorialFeaturesSection extends StatelessWidget {
  const _EditorialFeaturesSection({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final isWide = width >= 900;
    final mobile = isMobileWidth(width);

    const features = <_EditorialFeatureItem>[
      _EditorialFeatureItem(
        index: '01',
        tag: 'WEIGHTED MATCH SCORING',
        icon: Icons.psychology_outlined,
        title: 'AI Smart Matching',
        description:
            'Every room is scored across budget fit, city proximity, and requested amenities so the strongest options rise straight to the top.',
      ),
      _EditorialFeatureItem(
        index: '02',
        tag: 'GEOSPATIAL DISCOVERY',
        icon: Icons.map_outlined,
        title: 'Interactive Map Explorer',
        description:
            'Inspect verified boarding house pins with live price caps, real-time vacancy toggles, and multi-amenity filtering across every city.',
      ),
      _EditorialFeatureItem(
        index: '03',
        tag: 'TIERED MARKET MODELS',
        icon: Icons.insights_outlined,
        title: 'Transparent Pricing Insights',
        description:
            'Tiered AI room classifications (Basic, Standard, Premium) and local demand pricing models help seekers compare monthly rates with clarity.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Asymmetric Editorial Section Header
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 20,
                          height: 2,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'ARCHITECTURAL PRECISION',
                          style: AppTypography.eyebrow(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Built for clarity from search to move-in',
                      style: AppTypography.display(
                        34,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 1.12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 40),
              const Expanded(
                flex: 4,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Designed for students, working professionals, and boarding house owners who value structured data over guesswork.',
                    style: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 15,
                      color: AppColors.textSecondary,
                      height: 1.55,
                    ),
                  ),
                ),
              ),
            ],
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(width: 18, height: 2, color: AppColors.secondary),
                  const SizedBox(width: 8),
                  Text(
                    'ARCHITECTURAL PRECISION',
                    style: AppTypography.eyebrow(size: 10.5),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Built for clarity from search to move-in',
                style: AppTypography.display(
                  mobile ? 26 : 30,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.14,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Designed for students, working professionals, and boarding house owners who value structured data over guesswork.',
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 14.5,
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
            ],
          ),

        SizedBox(height: mobile ? 26 : 38),

        // 3-Column Numbered Showcase Cards
        if (isWide)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (int i = 0; i < features.length; i++) ...<Widget>[
                  Expanded(
                    flex: i == 0 ? 11 : 10,
                    child: _EditorialFeatureCard(item: features[i]),
                  ),
                  if (i < features.length - 1) const SizedBox(width: 20),
                ],
              ],
            ),
          )
        else
          Column(
            children: <Widget>[
              for (int i = 0; i < features.length; i++) ...<Widget>[
                _EditorialFeatureCard(item: features[i]),
                if (i < features.length - 1) const SizedBox(height: 16),
              ],
            ],
          ),
      ],
    );
  }
}

class _EditorialFeatureItem {
  const _EditorialFeatureItem({
    required this.index,
    required this.tag,
    required this.icon,
    required this.title,
    required this.description,
  });

  final String index;
  final String tag;
  final IconData icon;
  final String title;
  final String description;
}

class _EditorialFeatureCard extends StatefulWidget {
  const _EditorialFeatureCard({required this.item});

  final _EditorialFeatureItem item;

  @override
  State<_EditorialFeatureCard> createState() => _EditorialFeatureCardState();
}

class _EditorialFeatureCardState extends State<_EditorialFeatureCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 165),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _hovered ? AppColors.borderStrong : AppColors.border,
          ),
          boxShadow: _hovered ? AppShadows.cardHover : AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  item.index,
                  style: AppTypography.mono(
                    28,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary,
                    height: 1.0,
                  ),
                ),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _hovered
                        ? AppColors.primaryLight
                        : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _hovered
                          ? AppColors.primary.withValues(alpha: 0.3)
                          : AppColors.border,
                    ),
                  ),
                  child: Icon(
                    item.icon,
                    color: AppColors.primary,
                    size: 21,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Divider(color: AppColors.divider, height: 1),
            const SizedBox(height: 18),
            Text(
              item.title,
              style: AppTypography.display(
                20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              item.description,
              style: const TextStyle(
                fontFamily: AppTypography.bodyFamily,
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              item.tag,
              style: AppTypography.mono(
                10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArchitecturalFooter extends StatelessWidget {
  const _ArchitecturalFooter({
    required this.mobile,
    required this.onNavigate,
  });

  final bool mobile;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.darkSurface,
        border: Border(
          top: BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 20 : 28,
        vertical: mobile ? 36 : 48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 28,
                runSpacing: 22,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  // Monogram + Fraunces Wordmark
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text(
                                'BH',
                                style: AppTypography.display(
                                  15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.scaffoldBackground,
                                  height: 1.0,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 6,
                              child: Container(
                                width: 14,
                                height: 2,
                                decoration: BoxDecoration(
                                  color: AppColors.secondary,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              'BH FINDER',
                              style: AppTypography.display(
                                19,
                                fontWeight: FontWeight.w700,
                                color: AppColors.scaffoldBackground,
                                height: 1.05,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'AI-POWERED PROPERTY INTELLIGENCE',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.mono(
                                9.8,
                                fontWeight: FontWeight.w600,
                                color: AppColors.darkTextMuted,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Quick Navigation Links
                  Wrap(
                    spacing: 18,
                    runSpacing: 8,
                    children: <Widget>[
                      _FooterLink(
                        label: 'Search',
                        onTap: () => onNavigate('/'),
                      ),
                      _FooterLink(
                        label: 'Map Explorer',
                        onTap: () => onNavigate('/map'),
                      ),
                      _FooterLink(
                        label: 'Owner Sign In',
                        onTap: () => onNavigate('/login'),
                      ),
                      _FooterLink(
                        label: 'Register',
                        onTap: () => onNavigate('/register'),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 28),
              Divider(
                color: Colors.white.withValues(alpha: 0.12),
                height: 1,
              ),
              const SizedBox(height: 20),

              Wrap(
                spacing: 16,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    'Connecting seekers with quality rooms through intelligent matching and live map discovery.',
                    style: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12.5,
                    ),
                  ),
                  Text(
                    '© 2026 BH FINDER',
                    style: AppTypography.mono(
                      11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.darkTextMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterLink extends StatefulWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_FooterLink> createState() => _FooterLinkState();
}

class _FooterLinkState extends State<_FooterLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 140),
            style: TextStyle(
              fontFamily: AppTypography.bodyFamily,
              color: _hovered
                  ? AppColors.scaffoldBackground
                  : Colors.white.withValues(alpha: 0.74),
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
            child: Text(widget.label),
          ),
        ),
      ),
    );
  }
}
