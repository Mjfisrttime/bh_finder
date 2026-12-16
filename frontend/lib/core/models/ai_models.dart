import '../config/app_config.dart';
import '../utils/json_parsers.dart';

/// Live AI price preview returned by `POST /api/owner/price-preview`.
class PricePreviewResult {
  const PricePreviewResult({
    required this.tier,
    required this.tierLabel,
    required this.price,
    required this.minPrice,
    required this.maxPrice,
    required this.confidence,
    required this.mode,
    required this.qualityScore,
    required this.amenityCount,
    required this.samples,
    required this.method,
  });

  final String tier;
  final String tierLabel;
  final double price;
  final double minPrice;
  final double maxPrice;
  final String confidence;
  final String mode;
  final double qualityScore;
  final int amenityCount;
  final int samples;
  final String method;

  factory PricePreviewResult.fromJson(Map<String, dynamic> json) {
    final rawTier = parseString(json['tier'], fallback: 'MID');
    final rawTierLabel = parseNullableString(json['tier_label']);
    final price = parseDouble(
      json['price'] ?? json['recommended_price'] ?? json['predicted_price'],
    );
    return PricePreviewResult(
      tier: rawTier,
      tierLabel: rawTierLabel ?? tierCodeToLabel(rawTier),
      price: price,
      minPrice: parseDouble(json['min_price'], fallback: price * 0.9),
      maxPrice: parseDouble(json['max_price'], fallback: price * 1.1),
      confidence: parseString(json['confidence'], fallback: 'medium'),
      mode: parseString(json['mode'], fallback: 'market_average'),
      qualityScore: parseDouble(json['quality_score']),
      amenityCount: parseInt(json['amenity_count']),
      samples: parseInt(json['samples'] ?? json['training_samples']),
      method: parseString(json['method']),
    );
  }
}

/// Per-room AI pricing recommendation inside `/api/owner/pricing-insights`.
class RoomPricingInsight {
  const RoomPricingInsight({
    required this.id,
    required this.roomNumber,
    required this.currentPrice,
    required this.recommendedPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.priceDiff,
    required this.priceDiffPercent,
    required this.priceStatus,
    required this.tier,
    required this.tierLabel,
    required this.qualityScore,
    required this.amenityCount,
    required this.confidence,
    required this.mode,
    required this.method,
    required this.samples,
    required this.capacity,
    required this.status,
    required this.hasWifi,
    required this.hasAc,
    required this.hasBathroom,
    required this.hasKitchen,
    required this.hasParking,
    this.bhId,
    this.bhName,
    this.photoUrl,
  });

  final int id;
  final int? bhId;
  final String? bhName;
  final String roomNumber;
  final double currentPrice;
  final double recommendedPrice;
  final double minPrice;
  final double maxPrice;
  final double priceDiff;
  final double priceDiffPercent;
  final String priceStatus; // optimal | high | low
  final String tier;
  final String tierLabel;
  final double qualityScore;
  final int amenityCount;
  final String confidence;
  final String mode;
  final String method;
  final int samples;
  final int capacity;
  final String status;
  final bool hasWifi;
  final bool hasAc;
  final bool hasBathroom;
  final bool hasKitchen;
  final bool hasParking;
  final String? photoUrl;

  String? get resolvedPhotoUrl => AppConfig.resolvePhotoUrl(photoUrl);
  bool get isOptimal => priceStatus.toLowerCase() == 'optimal';
  bool get isHigh => priceStatus.toLowerCase() == 'high';
  bool get isLow => priceStatus.toLowerCase() == 'low';
  bool get isUnknown =>
      priceStatus.toLowerCase() == 'unknown' ||
      (!isOptimal && !isHigh && !isLow);

  factory RoomPricingInsight.fromJson(Map<String, dynamic> json) {
    final rec = parseJsonMap(
      json['recommendation'] ?? json['ai_recommendation'] ?? json['prediction'],
    );
    final hasWifi = parseBool(json['has_wifi']);
    final hasAc = parseBool(json['has_ac']);
    final hasBathroom = parseBool(json['has_bathroom']);
    final hasKitchen = parseBool(json['has_kitchen']);
    final hasParking = parseBool(json['has_parking']);

    final computedAmenityCount = (hasWifi ? 1 : 0) +
        (hasAc ? 1 : 0) +
        (hasBathroom ? 1 : 0) +
        (hasKitchen ? 1 : 0) +
        (hasParking ? 1 : 0);

    final currentPrice = parseDouble(json['current_price'] ?? json['price']);
    final recommendedPrice = parseDouble(
      json['recommended_price'] ??
          json['predicted_price'] ??
          rec['price'] ??
          rec['recommended_price'],
    );

    final diff = parseNullableDouble(
          json['price_diff'] ?? json['difference'] ?? rec['price_diff'],
        ) ??
        (currentPrice - recommendedPrice);

    final diffPct = parseNullableDouble(
          json['price_diff_percent'] ??
              json['diff_percent'] ??
              rec['price_diff_percent'],
        ) ??
        (recommendedPrice > 0 ? ((diff / recommendedPrice) * 100.0) : 0.0);

    String inferPriceStatus() {
      if (recommendedPrice <= 0) return 'unknown';
      if (diffPct > 10) return 'high';
      if (diffPct < -10) return 'low';
      return 'optimal';
    }

    final rawTier = parseString(
      json['tier'] ?? rec['tier'],
      fallback: 'MID',
    );
    final rawTierLabel = parseNullableString(
      json['tier_label'] ?? rec['tier_label'],
    );

    return RoomPricingInsight(
      id: parseInt(json['id'] ?? json['room_id']),
      bhId: parseNullableInt(json['bh_id']),
      bhName: parseNullableString(json['bh_name']),
      roomNumber: parseString(json['room_number']),
      currentPrice: currentPrice,
      recommendedPrice: recommendedPrice,
      minPrice: parseDouble(
        json['min_price'] ?? rec['min_price'],
        fallback: recommendedPrice * 0.9,
      ),
      maxPrice: parseDouble(
        json['max_price'] ?? rec['max_price'],
        fallback: recommendedPrice * 1.1,
      ),
      priceDiff: diff,
      priceDiffPercent: diffPct,
      priceStatus: parseString(
        json['price_status'] ?? json['comparison_status'] ?? rec['price_status'],
        fallback: inferPriceStatus(),
      ),
      tier: rawTier,
      tierLabel: rawTierLabel ?? tierCodeToLabel(rawTier),
      qualityScore: parseDouble(json['quality_score'] ?? rec['quality_score']),
      amenityCount: parseInt(
        json['amenity_count'] ?? rec['amenity_count'],
        fallback: computedAmenityCount,
      ),
      confidence: parseString(
        json['confidence'] ?? rec['confidence'],
        fallback: 'medium',
      ),
      mode: parseString(
        json['mode'] ?? rec['mode'],
        fallback: 'market_average',
      ),
      method: parseString(json['method'] ?? rec['method']),
      samples: parseInt(json['samples'] ?? rec['samples']),
      capacity: parseInt(json['capacity'], fallback: 1),
      status: parseString(json['status'], fallback: 'available'),
      hasWifi: hasWifi,
      hasAc: hasAc,
      hasBathroom: hasBathroom,
      hasKitchen: hasKitchen,
      hasParking: hasParking,
      photoUrl: parseNullableString(json['photo_url']),
    );
  }
}

/// Boarding house container with per-room pricing insights.
class BoardingHousePricingGroup {
  const BoardingHousePricingGroup({
    required this.id,
    required this.name,
    required this.city,
    required this.address,
    required this.rooms,
  });

  final int id;
  final String name;
  final String city;
  final String address;
  final List<RoomPricingInsight> rooms;

  factory BoardingHousePricingGroup.fromJson(Map<String, dynamic> json) {
    final bhId = parseInt(json['id']);
    final bhName = parseString(json['name']);
    final rooms = parseJsonList(json['rooms']).map((item) {
      final map = Map<String, dynamic>.from(parseJsonMap(item));
      map.putIfAbsent('bh_id', () => bhId);
      map.putIfAbsent('bh_name', () => bhName);
      return RoomPricingInsight.fromJson(map);
    }).toList();

    return BoardingHousePricingGroup(
      id: bhId,
      name: bhName,
      city: parseString(json['city']),
      address: parseString(json['address']),
      rooms: rooms,
    );
  }
}

/// Amenity demand statistics over the last 30 days in a city.
class AmenityDemand {
  const AmenityDemand({
    required this.key,
    required this.name,
    required this.count,
    required this.percentage,
  });

  final String key;
  final String name;
  final int count;
  final double percentage;

  static String _prettyAmenityName(String rawKey) {
    switch (rawKey.trim().toLowerCase()) {
      case 'wifi':
      case 'wants_wifi':
      case 'has_wifi':
        return 'WiFi';
      case 'ac':
      case 'wants_ac':
      case 'has_ac':
        return 'Aircon';
      case 'bathroom':
      case 'wants_bathroom':
      case 'has_bathroom':
        return 'Private Bath';
      case 'kitchen':
      case 'wants_kitchen':
      case 'has_kitchen':
        return 'Kitchen';
      case 'parking':
      case 'wants_parking':
      case 'has_parking':
        return 'Parking';
      default:
        return rawKey;
    }
  }

  factory AmenityDemand.fromJson(Map<String, dynamic> json, {String? keyHint}) {
    final key = parseString(
      json['key'] ?? json['amenity'] ?? keyHint ?? json['name'],
    );
    final name = parseString(
      json['name'] ?? json['label'],
      fallback: _prettyAmenityName(key),
    );
    return AmenityDemand(
      key: key,
      name: name,
      count: parseInt(json['count'] ?? json['searches']),
      percentage: parseDouble(json['percentage'] ?? json['percent'] ?? json['rate']),
    );
  }
}

/// Seeker budget bucket distribution entry.
class BudgetRangeBucket {
  const BudgetRangeBucket({
    required this.label,
    required this.count,
    required this.percentage,
    this.min,
    this.max,
  });

  final String label;
  final int count;
  final double percentage;
  final double? min;
  final double? max;

  factory BudgetRangeBucket.fromJson(
    Map<String, dynamic> json, {
    String? labelHint,
  }) {
    return BudgetRangeBucket(
      label: parseString(json['label'] ?? json['range'] ?? labelHint),
      count: parseInt(json['count']),
      percentage: parseDouble(json['percentage'] ?? json['percent']),
      min: parseNullableDouble(json['min']),
      max: parseNullableDouble(json['max']),
    );
  }
}

/// City-level seeker demand and market analysis.
class CityMarketAnalysis {
  const CityMarketAnalysis({
    required this.city,
    required this.totalSearches,
    required this.avgBudget,
    required this.minBudget,
    required this.maxBudget,
    required this.avgRoomPrice,
    required this.totalRooms,
    required this.availableRooms,
    required this.amenityDemand,
    required this.budgetRanges,
    this.periodDays = 30,
  });

  final String city;
  final int totalSearches;
  final double avgBudget;
  final double minBudget;
  final double maxBudget;
  final double avgRoomPrice;
  final int totalRooms;
  final int availableRooms;
  final List<AmenityDemand> amenityDemand;
  final List<BudgetRangeBucket> budgetRanges;
  final int periodDays;

  factory CityMarketAnalysis.fromJson(
    Map<String, dynamic> json, {
    String? cityHint,
  }) {
    final rawAmenities = json['amenity_demand'] ?? json['amenities_demand'];
    final List<AmenityDemand> amenityList = <AmenityDemand>[];
    if (rawAmenities is List) {
      for (final item in rawAmenities) {
        amenityList.add(AmenityDemand.fromJson(parseJsonMap(item)));
      }
    } else if (rawAmenities is Map) {
      rawAmenities.forEach((k, v) {
        final key = k.toString();
        if (v is Map) {
          amenityList.add(
            AmenityDemand.fromJson(parseJsonMap(v), keyHint: key),
          );
        } else {
          amenityList.add(
            AmenityDemand(
              key: key,
              name: AmenityDemand.fromJson(const {}, keyHint: key).name,
              count: 0,
              percentage: parseDouble(v),
            ),
          );
        }
      });
    }

    final rawBuckets = json['budget_ranges'] ?? json['budget_distribution'];
    final List<BudgetRangeBucket> bucketList = <BudgetRangeBucket>[];
    if (rawBuckets is List) {
      for (final item in rawBuckets) {
        bucketList.add(BudgetRangeBucket.fromJson(parseJsonMap(item)));
      }
    } else if (rawBuckets is Map) {
      rawBuckets.forEach((k, v) {
        final label = k.toString();
        if (v is Map) {
          bucketList.add(
            BudgetRangeBucket.fromJson(parseJsonMap(v), labelHint: label),
          );
        } else {
          bucketList.add(
            BudgetRangeBucket(
              label: label,
              count: parseInt(v),
              percentage: 0,
            ),
          );
        }
      });
    }

    return CityMarketAnalysis(
      city: parseString(json['city'] ?? cityHint),
      totalSearches: parseInt(json['total_searches'] ?? json['search_count']),
      avgBudget: parseDouble(json['avg_budget'] ?? json['average_budget']),
      minBudget: parseDouble(json['min_budget']),
      maxBudget: parseDouble(json['max_budget']),
      avgRoomPrice: parseDouble(json['avg_room_price'] ?? json['avg_price']),
      totalRooms: parseInt(json['total_rooms']),
      availableRooms: parseInt(json['available_rooms']),
      amenityDemand: amenityList,
      budgetRanges: bucketList,
      periodDays: parseInt(json['period_days'], fallback: 30),
    );
  }
}

/// Learned regression weights for a city-level legacy model or a specific tier (`LOW`, `MID`, `HIGH`).
class TierModelWeights {
  const TierModelWeights({
    required this.city,
    required this.tierLabel,
    required this.wBudget,
    required this.wWifi,
    required this.wAc,
    required this.wBathroom,
    required this.wKitchen,
    required this.wParking,
    required this.bias,
    required this.trainingSamples,
    required this.finalError,
    required this.isTrained,
    this.tier,
    this.lastTrained,
    this.modelVersion,
  });

  final String city;
  final String? tier;
  final String tierLabel;
  final double wBudget;
  final double wWifi;
  final double wAc;
  final double wBathroom;
  final double wKitchen;
  final double wParking;
  final double bias;
  final int trainingSamples;
  final double finalError;
  final String? lastTrained;
  final String? modelVersion;
  final bool isTrained;

  factory TierModelWeights.fromJson(
    Map<String, dynamic> json, {
    String? cityHint,
    String? tierHint,
  }) {
    final tier = parseNullableString(json['tier'] ?? tierHint);
    final samples = parseInt(json['training_samples'] ?? json['samples']);
    final lastTrained = parseNullableString(json['last_trained']);

    return TierModelWeights(
      city: parseString(json['city'] ?? cityHint),
      tier: tier,
      tierLabel: parseString(
        json['tier_label'],
        fallback: tier == null ? 'LEGACY' : tierCodeToLabel(tier),
      ),
      wBudget: parseDouble(json['w_budget']),
      wWifi: parseDouble(json['w_wifi']),
      wAc: parseDouble(json['w_ac']),
      wBathroom: parseDouble(json['w_bathroom']),
      wKitchen: parseDouble(json['w_kitchen']),
      wParking: parseDouble(json['w_parking']),
      bias: parseDouble(json['bias']),
      trainingSamples: samples,
      finalError: parseDouble(json['final_error']),
      lastTrained: lastTrained,
      modelVersion: parseNullableString(json['model_version']),
      isTrained: parseBool(
        json['is_trained'],
        fallback: samples > 0 || lastTrained != null,
      ),
    );
  }
}

/// Model training readiness & weight summary for a single city.
class CityModelStatus {
  const CityModelStatus({
    required this.city,
    required this.totalSamples,
    required this.isTrained,
    required this.mode,
    required this.tieredModels,
    required this.tierSampleCounts,
    this.legacyModel,
    this.lastTrained,
  });

  final String city;
  final int totalSamples;
  final bool isTrained;
  final String mode;
  final TierModelWeights? legacyModel;
  final Map<String, TierModelWeights> tieredModels;
  final Map<String, int> tierSampleCounts;
  final String? lastTrained;

  factory CityModelStatus.fromJson(
    Map<String, dynamic> json, {
    String? cityHint,
  }) {
    final city = parseString(json['city'] ?? cityHint);

    final rawLegacy = json['legacy_model'] ?? json['legacy'];
    final legacyModel = rawLegacy is Map && rawLegacy.isNotEmpty
        ? TierModelWeights.fromJson(parseJsonMap(rawLegacy), cityHint: city)
        : null;

    final tieredModels = _parseTieredModelsMap(
      json['tiered_models'] ?? json['tiers'],
      cityHint: city,
    );

    final tierSampleCounts = _parseTierIntMap(
      json['tier_sample_counts'] ?? json['samples_by_tier'],
    );

    final totalSamples = parseInt(
      json['total_samples'] ?? json['training_samples'] ?? json['samples'],
      fallback: tierSampleCounts.values.fold<int>(0, (a, b) => a + b),
    );

    final hasTrainedModel =
        (legacyModel?.isTrained ?? false) ||
        tieredModels.values.any((m) => m.isTrained);

    return CityModelStatus(
      city: city,
      totalSamples: totalSamples,
      isTrained: parseBool(
        json['is_trained'] ?? json['trained'],
        fallback: hasTrainedModel,
      ),
      mode: parseString(
        json['mode'] ?? json['active_mode'],
        fallback: tieredModels.isNotEmpty
            ? 'tiered_ml'
            : (legacyModel != null ? 'legacy_ml' : 'fallback'),
      ),
      legacyModel: legacyModel,
      tieredModels: tieredModels,
      tierSampleCounts: tierSampleCounts,
      lastTrained: parseNullableString(
        json['last_trained'] ?? legacyModel?.lastTrained,
      ),
    );
  }
}

/// Full response payload for `GET /api/owner/pricing-insights`.
class PricingInsightsResponse {
  const PricingInsightsResponse({
    required this.boardingHouses,
    required this.citiesAnalysis,
    required this.modelStatus,
  });

  final List<BoardingHousePricingGroup> boardingHouses;
  final Map<String, CityMarketAnalysis> citiesAnalysis;
  final Map<String, CityModelStatus> modelStatus;

  factory PricingInsightsResponse.fromJson(Map<String, dynamic> json) {
    final houses = parseJsonList(json['boarding_houses'])
        .map((e) => BoardingHousePricingGroup.fromJson(parseJsonMap(e)))
        .toList();

    final analysisMap = <String, CityMarketAnalysis>{};
    parseJsonMap(json['cities_analysis']).forEach((city, val) {
      analysisMap[city] = CityMarketAnalysis.fromJson(
        parseJsonMap(val),
        cityHint: city,
      );
    });

    final statusMap = <String, CityModelStatus>{};
    parseJsonMap(json['model_status']).forEach((city, val) {
      statusMap[city] = CityModelStatus.fromJson(
        parseJsonMap(val),
        cityHint: city,
      );
    });

    return PricingInsightsResponse(
      boardingHouses: houses,
      citiesAnalysis: analysisMap,
      modelStatus: statusMap,
    );
  }
}

/// Training history row from `model_training_log`.
class TrainingLogEntry {
  const TrainingLogEntry({
    required this.id,
    required this.city,
    required this.samplesUsed,
    required this.modelType,
    this.finalError,
    this.iterations,
    this.trainedAt,
    this.tier,
  });

  final int id;
  final String city;
  final int samplesUsed;
  final double? finalError;
  final int? iterations;
  final String? trainedAt;
  final String? tier;
  final String modelType;

  String get displayTier =>
      tier == null || tier!.isEmpty ? 'ALL' : tierCodeToLabel(tier);

  factory TrainingLogEntry.fromJson(Map<String, dynamic> json) {
    return TrainingLogEntry(
      id: parseInt(json['id']),
      city: parseString(json['city']),
      samplesUsed: parseInt(json['samples_used']),
      finalError: parseNullableDouble(json['final_error']),
      iterations: parseNullableInt(json['iterations']),
      trainedAt: parseNullableString(json['trained_at']),
      tier: parseNullableString(json['tier']),
      modelType: parseString(json['model_type'], fallback: 'TIERED'),
    );
  }
}

/// Per-city AI status summary returned inside `GET /api/admin/ai/status`.
class CityAiAdminSummary {
  const CityAiAdminSummary({
    required this.city,
    required this.trainingSamples,
    required this.totalRooms,
    required this.tierCounts,
    required this.tierSampleCounts,
    required this.tieredModels,
    required this.isTrained,
    this.legacyModel,
    this.lastTrained,
  });

  final String city;
  final int trainingSamples;
  final int totalRooms;
  final Map<String, int> tierCounts;
  final Map<String, int> tierSampleCounts;
  final TierModelWeights? legacyModel;
  final Map<String, TierModelWeights> tieredModels;
  final bool isTrained;
  final String? lastTrained;

  factory CityAiAdminSummary.fromJson(
    Map<String, dynamic> json, {
    String? cityHint,
  }) {
    final city = parseString(json['city'] ?? cityHint);
    final rawLegacy = json['legacy_model'] ?? json['legacy_weights'];
    final legacyModel = rawLegacy is Map && rawLegacy.isNotEmpty
        ? TierModelWeights.fromJson(parseJsonMap(rawLegacy), cityHint: city)
        : null;

    final tieredModels = _parseTieredModelsMap(
      json['tiered_models'] ?? json['tiered_weights'] ?? json['tiers'],
      cityHint: city,
    );

    final tierCounts = _parseTierIntMap(
      json['tier_counts'] ?? json['room_tiers'] ?? json['tier_breakdown'],
    );
    final tierSampleCounts = _parseTierIntMap(
      json['tier_sample_counts'] ?? json['training_samples_by_tier'],
    );

    final isTrained = parseBool(
      json['is_trained'],
      fallback: (legacyModel?.isTrained ?? false) ||
          tieredModels.values.any((m) => m.isTrained),
    );

    return CityAiAdminSummary(
      city: city,
      trainingSamples: parseInt(
        json['training_samples'] ?? json['total_samples'] ?? json['samples'],
      ),
      totalRooms: parseInt(
        json['total_rooms'] ?? json['rooms_count'],
        fallback: tierCounts.values.fold<int>(0, (a, b) => a + b),
      ),
      tierCounts: tierCounts,
      tierSampleCounts: tierSampleCounts,
      legacyModel: legacyModel,
      tieredModels: tieredModels,
      isTrained: isTrained,
      lastTrained: parseNullableString(
        json['last_trained'] ?? legacyModel?.lastTrained,
      ),
    );
  }
}

/// Full response payload for `GET /api/admin/ai/status`.
class AiAdminStatusResponse {
  const AiAdminStatusResponse({
    required this.cities,
    required this.trainingLogs,
    required this.totalTrainingSamples,
    required this.trainedCitiesCount,
  });

  final List<CityAiAdminSummary> cities;
  final List<TrainingLogEntry> trainingLogs;
  final int totalTrainingSamples;
  final int trainedCitiesCount;

  factory AiAdminStatusResponse.fromJson(Map<String, dynamic> json) {
    final rawCities = json['cities'];
    final List<CityAiAdminSummary> cityList = <CityAiAdminSummary>[];
    if (rawCities is List) {
      for (final item in rawCities) {
        cityList.add(CityAiAdminSummary.fromJson(parseJsonMap(item)));
      }
    } else if (rawCities is Map) {
      rawCities.forEach((city, val) {
        cityList.add(
          CityAiAdminSummary.fromJson(
            parseJsonMap(val),
            cityHint: city.toString(),
          ),
        );
      });
    }

    final logs = parseJsonList(json['training_logs'] ?? json['logs'])
        .map((e) => TrainingLogEntry.fromJson(parseJsonMap(e)))
        .toList();

    final computedTotalSamples = cityList.fold<int>(
      0,
      (sum, c) => sum + c.trainingSamples,
    );
    final computedTrainedCities = cityList.where((c) => c.isTrained).length;

    return AiAdminStatusResponse(
      cities: cityList,
      trainingLogs: logs,
      totalTrainingSamples: parseInt(
        json['total_training_samples'],
        fallback: computedTotalSamples,
      ),
      trainedCitiesCount: parseInt(
        json['trained_cities_count'] ?? json['trained_cities'],
        fallback: computedTrainedCities,
      ),
    );
  }
}

/// Response payload for `POST /api/admin/ai/train`.
class TrainRunResult {
  const TrainRunResult({
    required this.message,
    required this.citiesTrained,
    required this.roomsReclassified,
    required this.details,
    this.modelsTrained = 0,
    this.modelsSkipped = 0,
    this.success = true,
  });

  final String message;
  final List<String> citiesTrained;
  final int roomsReclassified;
  final int modelsTrained;
  final int modelsSkipped;
  final Map<String, dynamic> details;
  final bool success;

  bool get hasTrainedModels => modelsTrained > 0;

  factory TrainRunResult.fromJson(
    Map<String, dynamic> json, {
    String? fallbackMessage,
  }) {
    final cities = parseJsonList(json['cities_trained'] ?? json['cities'])
        .map((e) => parseString(e))
        .where((e) => e.isNotEmpty)
        .toList();
    final details = parseJsonMap(json['results'] ?? json['details'] ?? json);

    int? parsedTrained = parseNullableInt(
      json['models_trained'] ?? details['models_trained'],
    );
    int? parsedSkipped = parseNullableInt(
      json['models_skipped'] ?? details['models_skipped'],
    );

    if (parsedTrained == null || parsedSkipped == null) {
      int inferredTrained = 0;
      int inferredSkipped = 0;

      void walk(dynamic node) {
        if (node is Map) {
          if (node.containsKey('status')) {
            final status = parseString(node['status']).trim().toLowerCase();
            if (status == 'trained' || status == 'success') {
              inferredTrained++;
            } else if (status == 'skipped' ||
                status == 'insufficient_data' ||
                status == 'insufficient_samples') {
              inferredSkipped++;
            }
          } else if (node.containsKey('trained') && node['trained'] is bool) {
            if (node['trained'] == true) {
              inferredTrained++;
            } else {
              inferredSkipped++;
            }
          } else {
            for (final value in node.values) {
              walk(value);
            }
          }
        }
      }

      if (json['results'] is Map) {
        walk(json['results']);
      }
      parsedTrained ??= inferredTrained;
      parsedSkipped ??= inferredSkipped;
    }

    return TrainRunResult(
      message: parseString(
        json['message'],
        fallback: fallbackMessage ?? 'AI model training completed.',
      ),
      citiesTrained: cities,
      roomsReclassified: parseInt(
        json['rooms_reclassified'] ?? json['classified_rooms'],
      ),
      modelsTrained: parsedTrained,
      modelsSkipped: parsedSkipped,
      details: details,
      success: parseBool(json['success'], fallback: true),
    );
  }
}

Map<String, TierModelWeights> _parseTieredModelsMap(
  dynamic raw, {
  required String cityHint,
}) {
  final result = <String, TierModelWeights>{};
  if (raw is Map) {
    raw.forEach((tierKey, val) {
      if (val is Map && val.isNotEmpty) {
        final key = tierKey.toString().toUpperCase();
        result[key] = TierModelWeights.fromJson(
          parseJsonMap(val),
          cityHint: cityHint,
          tierHint: key,
        );
      }
    });
  } else if (raw is List) {
    for (final item in raw) {
      final map = parseJsonMap(item);
      final key = parseString(map['tier']).toUpperCase();
      if (key.isNotEmpty) {
        result[key] = TierModelWeights.fromJson(
          map,
          cityHint: cityHint,
          tierHint: key,
        );
      }
    }
  }
  return result;
}

Map<String, int> _parseTierIntMap(dynamic raw) {
  final result = <String, int>{};
  if (raw is Map) {
    raw.forEach((k, v) {
      result[k.toString().toUpperCase()] = parseInt(v);
    });
  }
  return result;
}
