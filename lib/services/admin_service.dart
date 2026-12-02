import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/crop_education_data.dart';

class MarketPriceItem {
  final String id;
  final String cropName;
  final String mandiName;
  final String district;
  final String state;
  double currentPrice; // per Quintal (in ₹)
  double previousPrice;
  final String unit;
  DateTime lastUpdated;

  MarketPriceItem({
    required this.id,
    required this.cropName,
    required this.mandiName,
    required this.district,
    this.state = 'Maharashtra',
    required this.currentPrice,
    required this.previousPrice,
    this.unit = 'Quintal',
    DateTime? lastUpdated,
  }) : lastUpdated = lastUpdated ?? DateTime.now();

  factory MarketPriceItem.fromJson(Map<String, dynamic> json, String docId) {
    final rawState = (json['state'] ?? '').toString().trim();
    return MarketPriceItem(
      id: docId,
      cropName: (json['cropName'] ?? '').toString().trim(),
      mandiName: (json['mandiName'] ?? '').toString().trim(),
      district: (json['district'] ?? '').toString().trim(),
      state: rawState.isEmpty ? 'Maharashtra' : rawState,
      currentPrice: (json['currentPrice'] ?? 0).toDouble(),
      previousPrice: (json['previousPrice'] ?? 0).toDouble(),
      unit: (json['unit'] ?? 'Quintal').toString().trim().isEmpty
          ? 'Quintal'
          : json['unit'].toString().trim(),
      lastUpdated: (json['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cropName': cropName,
      'mandiName': mandiName,
      'district': district,
      'state': state,
      'currentPrice': currentPrice,
      'previousPrice': previousPrice,
      'unit': unit,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }

  double get changePercentage {
    if (previousPrice == 0) return 0.0;
    return ((currentPrice - previousPrice) / previousPrice) * 100;
  }

  bool get isUp => currentPrice >= previousPrice;
}

class AdminService extends ChangeNotifier {
  // Singleton pattern for global access across app
  static final AdminService _instance = AdminService._internal();
  factory AdminService() => _instance;
  AdminService._internal() {
    _initDefaultData();
    _setupAuthAwareListener();
  }

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _marketSub;

  void _setupAuthAwareListener() {
    if (FirebaseAuth.instance.currentUser != null) {
      _listenToMarketPrices();
    }
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _listenToMarketPrices();
      } else {
        _marketSub?.cancel();
        _marketSub = null;
      }
    });
  }

  void _listenToMarketPrices() {
    _marketSub?.cancel();
    _marketSub = FirebaseFirestore.instance
        .collection('market_prices')
        .snapshots()
        .listen((snapshot) {
      final items = snapshot.docs
          .map((doc) => MarketPriceItem.fromJson(doc.data(), doc.id))
          .toList();
      if (items.isNotEmpty) {
        _marketPrices.clear();
        _marketPrices.addAll(items);
        notifyListeners();
      }
    }, onError: (e) {
      debugPrint('Market prices stream error: $e');
    });
  }

  final List<MarketPriceItem> _marketPrices = [];
  final Map<String, CropEducationData> _educationDataMap = {};

  List<MarketPriceItem> get marketPrices => List.unmodifiable(_marketPrices);

  CropEducationData? getEducationDataForCrop(String cropName) {
    return _educationDataMap[cropName.toLowerCase()];
  }

  List<CropEducationData> get allEducationData =>
      List.unmodifiable(_educationDataMap.values);

  void _initDefaultData() {
    // Initial Market Prices (Maharashtrian Mandis & major crops)
    _marketPrices.addAll([
      MarketPriceItem(
        id: '1',
        cropName: 'Cotton (Kapas)',
        mandiName: 'Nagpur APMC',
        district: 'Nagpur',
        currentPrice: 7450.0,
        previousPrice: 7200.0,
      ),
      MarketPriceItem(
        id: '2',
        cropName: 'Soybean',
        mandiName: 'Latur APMC',
        district: 'Latur',
        currentPrice: 4820.0,
        previousPrice: 4900.0,
      ),
      MarketPriceItem(
        id: '3',
        cropName: 'Sugarcane',
        mandiName: 'Kolhapur Mandi',
        district: 'Kolhapur',
        currentPrice: 3150.0,
        previousPrice: 3100.0,
      ),
      MarketPriceItem(
        id: '4',
        cropName: 'Wheat',
        mandiName: 'Nashik APMC',
        district: 'Nashik',
        currentPrice: 2680.0,
        previousPrice: 2600.0,
      ),
      MarketPriceItem(
        id: '5',
        cropName: 'Rice (Paddy)',
        mandiName: 'Bhandara Mandi',
        district: 'Bhandara',
        currentPrice: 2340.0,
        previousPrice: 2300.0,
      ),
      MarketPriceItem(
        id: '6',
        cropName: 'Turmeric',
        mandiName: 'Sangli APMC',
        district: 'Sangli',
        currentPrice: 13800.0,
        previousPrice: 13200.0,
      ),
      MarketPriceItem(
        id: '7',
        cropName: 'Onion',
        mandiName: 'Lasalgaon Mandi',
        district: 'Nashik',
        currentPrice: 2150.0,
        previousPrice: 2400.0,
      ),
    ]);

    // Initial Education Data with YouTube links
    final initialEducation = [
      CropEducationData(
        cropName: 'Cotton',
        writtenGuideText:
            'Cotton is a high-value cash crop in Maharashtra.\n\nBest Practices:\n1. Maintain 90x60 cm spacing for Bt-Cotton.\n2. Apply balanced N-P-K (120:60:60 kg/ha).\n3. Monitor for Pink Bollworm using pheromone traps (5 traps/acre).',
        audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
        relatedVideoUrls: [
          'https://www.youtube.com/watch?v=EHW8_RDL3NM',
          'https://www.youtube.com/watch?v=cprItIF0Esw',
        ],
        videoTitles: [
          'Scientific Cotton Cultivation & Pest Control',
          'Cotton Drip Irrigation & Yield Boosting Tips',
        ],
      ),
      CropEducationData(
        cropName: 'Soybean',
        writtenGuideText:
            'Soybean requires well-drained black cotton soil.\n\nBest Practices:\n1. Seed treatment with Rhizobium and PSB bio-fertilizers.\n2. Maintain seed rate of 30-35 kg/acre.\n3. Weed management within first 30 days is critical.',
        audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
        relatedVideoUrls: [
          'https://www.youtube.com/watch?v=rH1kpw3Luj8',
        ],
        videoTitles: [
          'Modern Soybean Farming Techniques in Maharashtra',
        ],
      ),
      CropEducationData(
        cropName: 'Sugarcane',
        writtenGuideText:
            'Sugarcane is a long-duration perennial crop.\n\nBest Practices:\n1. Trench planting method increases yield by 25%.\n2. Trash mulching helps conserve soil moisture.\n3. Timely earthing-up prevents lodging during heavy rains.',
        audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
        relatedVideoUrls: [
          'https://www.youtube.com/watch?v=OiRwe_0BBXw',
        ],
        videoTitles: [
          'High Density Sugarcane Farming Masterclass',
        ],
      ),
      CropEducationData(
        cropName: 'Wheat',
        writtenGuideText:
            'Rabi Wheat requires cool climate during growth.\n\nBest Practices:\n1. Sow between Nov 15 - Dec 10.\n2. Critical irrigation stages: Crown Root Initiation & Flowering.\n3. Spray Propiconazole if yellow rust symptoms appear.',
        audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
        relatedVideoUrls: [
          'https://www.youtube.com/watch?v=3SQ3l3fJ3gQ',
        ],
        videoTitles: [
          'Wheat Irrigation Scheduling & Disease Defense',
        ],
      ),
    ];

    for (var edu in initialEducation) {
      _educationDataMap[edu.cropName.toLowerCase()] = edu;
    }
  }

  // --- MARKET PRICE ACTIONS ---
  Future<void> updateMarketPrice(String id, double newPrice) async {
    final docRef = FirebaseFirestore.instance.collection('market_prices').doc(id);
    final docSnap = await docRef.get();

    if (docSnap.exists) {
      final oldPrice = (docSnap.data()?['currentPrice'] ?? 0).toDouble();
      await docRef.update({
        'currentPrice': newPrice,
        'previousPrice': oldPrice,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } else {
      final idx = _marketPrices.indexWhere((e) => e.id == id);
      if (idx != -1) {
        final item = _marketPrices[idx];
        await addMarketPrice(
          cropName: item.cropName,
          mandiName: item.mandiName,
          district: item.district,
          state: item.state,
          price: newPrice,
          unit: item.unit,
        );
      }
    }
  }

  Future<void> addMarketPrice({
    required String cropName,
    required String mandiName,
    required String district,
    required String state,
    required double price,
    String unit = 'Quintal',
  }) async {
    final cleanCrop = cropName.trim();
    final cleanMandi = mandiName.trim().isEmpty ? '$district APMC' : mandiName.trim();
    final cleanDistrict = district.trim();
    final cleanState = state.trim().isEmpty ? 'Maharashtra' : state.trim();
    final cleanUnit = unit.trim().isEmpty ? 'Quintal' : unit.trim();

    final collection = FirebaseFirestore.instance.collection('market_prices');
    final existingSnap = await collection.get();
    final existing = existingSnap.docs
        .map((d) => MarketPriceItem.fromJson(d.data(), d.id))
        .where((p) =>
            p.cropName.toLowerCase() == cleanCrop.toLowerCase() &&
            p.mandiName.toLowerCase() == cleanMandi.toLowerCase() &&
            p.district.toLowerCase() == cleanDistrict.toLowerCase() &&
            p.state.toLowerCase() == cleanState.toLowerCase())
        .firstOrNull;

    if (existing != null) {
      await collection.doc(existing.id).update({
        'currentPrice': price,
        'previousPrice': existing.currentPrice,
        'unit': cleanUnit,
        'state': cleanState,
        'district': cleanDistrict,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } else {
      final docRef = collection.doc();
      final newItem = MarketPriceItem(
        id: docRef.id,
        cropName: cleanCrop,
        mandiName: cleanMandi,
        district: cleanDistrict,
        state: cleanState,
        currentPrice: price,
        previousPrice: price * 0.95,
        unit: cleanUnit,
      );
      await docRef.set(newItem.toJson());
    }
  }

  List<String> _parseCsvRow(String line) {
    final List<String> result = [];
    final StringBuffer current = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (char == ',' && !inQuotes) {
        result.add(current.toString().trim());
        current.clear();
      } else {
        current.write(char);
      }
    }
    result.add(current.toString().trim());
    return result;
  }

  Future<int> importMarketPricesFromCsv(String csvText) async {
    int importedCount = 0;
    final lines = csvText.split(RegExp(r'\r?\n'));

    final collection = FirebaseFirestore.instance.collection('market_prices');
    final existingSnap = await collection.get();
    final existingItems = existingSnap.docs
        .map((d) => MarketPriceItem.fromJson(d.data(), d.id))
        .toList();

    // Column indices (default: Crop,Mandi,District,Price[,State[,Unit]])
    int cropIdx = 0;
    int mandiIdx = 1;
    int districtIdx = 2;
    int priceIdx = 3;
    int stateIdx = 4;
    int unitIdx = 5;
    bool headerChecked = false;

    WriteBatch batch = FirebaseFirestore.instance.batch();
    int batchOps = 0;

    for (var rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;

      final parts = _parseCsvRow(trimmed);
      if (parts.length < 4) continue;

      final lowerParts = parts.map((p) => p.toLowerCase()).toList();
      if (!headerChecked) {
        headerChecked = true;
        final looksLikeHeader = lowerParts.any((h) =>
            h.contains('crop') ||
            h.contains('commodity') ||
            h.contains('mandi') ||
            h.contains('price') ||
            h.contains('district') ||
            h.contains('state'));
        if (looksLikeHeader) {
          final cIdx = lowerParts.indexWhere((h) => h.contains('crop') || h.contains('commodity'));
          final mIdx = lowerParts.indexWhere((h) => h.contains('mandi') || h.contains('market'));
          final dIdx = lowerParts.indexWhere((h) => h.contains('district') || h.contains('city'));
          final pIdx = lowerParts.indexWhere((h) => h.contains('price') || h.contains('rate') || h.contains('modal'));
          final sIdx = lowerParts.indexWhere((h) => h.contains('state'));
          final uIdx = lowerParts.indexWhere((h) => h.contains('unit'));
          if (cIdx != -1) cropIdx = cIdx;
          if (mIdx != -1) mandiIdx = mIdx;
          if (dIdx != -1) districtIdx = dIdx;
          if (pIdx != -1) priceIdx = pIdx;
          if (sIdx != -1) stateIdx = sIdx;
          if (uIdx != -1) unitIdx = uIdx;
          continue;
        }
      }

      final crop = cropIdx < parts.length ? parts[cropIdx] : '';
      final mandi = mandiIdx < parts.length ? parts[mandiIdx] : '';
      final district = districtIdx < parts.length ? parts[districtIdx] : '';
      final priceRaw = priceIdx < parts.length ? parts[priceIdx].replaceAll(RegExp(r'[^0-9.]'), '') : '';
      final price = double.tryParse(priceRaw) ?? 0.0;
      final state = stateIdx < parts.length && parts[stateIdx].isNotEmpty
          ? parts[stateIdx]
          : 'Maharashtra';
      final unit = unitIdx < parts.length && parts[unitIdx].isNotEmpty
          ? parts[unitIdx]
          : 'Quintal';

      if (crop.isNotEmpty && price > 0) {
        final effectiveMandi = mandi.isEmpty ? 'Central APMC' : mandi;
        final effectiveDistrict = district.isEmpty ? 'Pune' : district;

        final existing = existingItems.where((p) =>
            p.cropName.toLowerCase() == crop.toLowerCase() &&
            p.mandiName.toLowerCase() == effectiveMandi.toLowerCase() &&
            p.district.toLowerCase() == effectiveDistrict.toLowerCase() &&
            p.state.toLowerCase() == state.toLowerCase()).firstOrNull;

        if (existing != null) {
          final docRef = collection.doc(existing.id);
          batch.update(docRef, {
            'currentPrice': price,
            'previousPrice': existing.currentPrice,
            'state': state,
            'district': effectiveDistrict,
            'unit': unit,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        } else {
          final docRef = collection.doc();
          final newItem = MarketPriceItem(
            id: docRef.id,
            cropName: crop,
            mandiName: effectiveMandi,
            district: effectiveDistrict,
            state: state,
            currentPrice: price,
            previousPrice: price * 0.95,
            unit: unit,
          );
          batch.set(docRef, newItem.toJson());
        }
        importedCount++;
        batchOps++;
        if (batchOps >= 400) {
          await batch.commit();
          batch = FirebaseFirestore.instance.batch();
          batchOps = 0;
        }
      }
    }

    if (batchOps > 0) {
      await batch.commit();
    }
    return importedCount;
  }

  // --- EDUCATION MEDIA ACTIONS ---
  void saveCropEducationData({
    required String cropName,
    required String writtenGuideText,
    required String audioUrl,
    required List<String> youtubeUrls,
    List<String>? videoTitles,
  }) {
    final key = cropName.trim().toLowerCase();
    _educationDataMap[key] = CropEducationData(
      cropName: cropName.trim(),
      writtenGuideText: writtenGuideText,
      audioUrl: audioUrl.isNotEmpty ? audioUrl : 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
      relatedVideoUrls: youtubeUrls,
      videoTitles: videoTitles ?? youtubeUrls.map((url) => '$cropName Educational Video Guide').toList(),
    );
    notifyListeners();
  }
}
