// Automatic FlutterFlow imports
import '/backend/schema/structs/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom widgets
import 'package:flutter/material.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/widgets/index.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:latlong2/latlong.dart' as ll;
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import '/custom_code/drivelegal_database.dart';

// Chat history cache to maintain messages across navigation/page switches in the session
class ChatHistoryCache {
  static List<Map<String, String>> messages = [
    {
      "role": "assistant",
      "text":
          "Hello! I am your DriveLegal AI assistant. I can help with traffic rules, zone fines, or drive instructions."
    }
  ];
}

class RouteNavigation extends StatefulWidget {
  const RouteNavigation({
    Key? key,
    this.width,
    this.height,
    this.vehicleType,
    this.language,
    this.onExitNavigation,
  }) : super(key: key);

  final double? width;
  final double? height;
  final String? vehicleType;
  final String? language;
  final Future Function()? onExitNavigation;

  @override
  _RouteNavigationState createState() => _RouteNavigationState();
}

class _RouteNavigationState extends State<RouteNavigation> {
  // Map and Navigation Core
  final MapController _mapController = MapController();
  bool _isMapReady = false;
  bool _isNavigating = false;
  bool _isInitializing = true;

  ll.LatLng? currentLocation;
  ll.LatLng? fromLocation;
  ll.LatLng? toLocation;
  String fromName = "";
  String toName = "";

  List<ll.LatLng> routePoints = [];
  double routeDistanceKm = 0.0;
  int routeDurationMinutes = 0;
  bool _isRouting = false;
  bool routeCalculated = false;

  // Local fallback databases to prevent external compilation issues
  static const Map<String, Map<String, int>> _localDefaultSpeedLimits = {
    'np': {'highway': 80, 'city': 40, 'rural': 60},
    'bd': {'highway': 80, 'city': 40, 'rural': 60},
    'lk': {'highway': 70, 'city': 50, 'rural': 60},
    'th': {'highway': 90, 'city': 50, 'rural': 80},
    'mm': {'highway': 80, 'city': 48, 'rural': 64},
    'bt': {'highway': 50, 'city': 30, 'rural': 40},
  };

  static const List<Map<String, dynamic>> _localMajorHighways = [
    {
      "country": "np",
      "name": "Prithvi Highway (H04)",
      "speed_limit": 80,
      "path": [
        {"lat": 27.7172, "lng": 85.3240},
        {"lat": 27.7550, "lng": 85.1210},
        {"lat": 27.7995, "lng": 85.0125},
        {"lat": 27.8711, "lng": 84.5512},
        {"lat": 28.2063, "lng": 83.9856}
      ]
    },
    {
      "country": "np",
      "name": "Mahendra Highway (H01)",
      "speed_limit": 80,
      "path": [
        {"lat": 26.4525, "lng": 87.2718},
        {"lat": 27.2014, "lng": 85.5012},
        {"lat": 27.6041, "lng": 84.1123},
        {"lat": 28.9650, "lng": 80.1744}
      ]
    }
  ];

  // Added Speed Limit State Variables
  int _displaySpeedLimit = 0;
  String _speedLimitSource = '';
  Color _speedLimitColor = const Color(0xFFC62828);

  // Zone State
  List<Map<String, dynamic>> detectedZones = [];
  bool _isScanningZones = false;
  String detectedCountryCode = "np"; // Default Nepal
  String currencyCode = "NPR";
  String selectedVehicleType = "Car";
  String selectedLanguage = "en";

  // Search Text fields & Optimization Caches
  final TextEditingController _fromController = TextEditingController();
  final TextEditingController _toController = TextEditingController();
  final FocusNode _toFocusNode = FocusNode();
  final Map<String, List<dynamic>> _searchCache = {};
  List<dynamic> _suggestions = [];
  bool _isSearching = false;
  Timer? _searchTimer;
  bool _isSearchingFromField = false;

  // TTS Voice state
  late FlutterTts _tts;

  // Voice Muting Toggles State
  bool _muteAll = false;
  bool _muteChallan = false;
  bool _muteZone = false;
  bool _muteNavigation = false;

  // Chatbox integration
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isAiLoading = false;
  bool _showChat = false;

  // GPS & Simulation Tracking state
  StreamSubscription<Position>? _gpsSubscription;
  bool _isSimulating = false;
  Timer? _simulationTimer;
  int _simulationIndex = 0;
  ll.LatLng? _navigationLoc;
  double _currentHeading = 0.0;
  bool _isRerouting = false;

  // Dynamic Turn-By-Turn Advisory Engine
  List<Map<String, dynamic>> _turnAdvisories = [];
  final Set<int> _announcedTurns = {};
  String _nextTurnText = "Proceed straight along the route";
  IconData _nextTurnIcon = Icons.navigation_rounded;

  // Active Alert Triggering State
  List<Map<String, dynamic>> _activeZones = [];
  final Set<String> _announcedApproaches = {};
  final Set<String> _announcedEntries = {};

  // Alert Banner
  bool _showBanner = false;
  String _bannerName = "";
  String _bannerSpeed = "";
  Color _bannerColor = const Color(0xFFFF9800);
  Timer? _bannerTimer;

  // UI state toggles
  bool _calcExpanded = false;

  // Auto/Manual Challan Calculator Core Fields
  double _currentSpeed = 0.0;
  double? _manualSpeedInput;
  final TextEditingController _manualSpeedController = TextEditingController();
  final Set<String> _selectedManualViolations = {};

  // Manual Challan Calculator State (Starts as false so the selection page is loaded first)
  bool _showCalculator = false;
  String _calcSelectedCountry = '';
  String _calcSelectedVehicle = '';
  String _calcSelectedZoneType = '';
  String _calcSelectedViolation = '';
  String _calcCurrency = 'NPR';
  List<Map<String, dynamic>> _calcResults = [];
  bool _calcShowResult = false;

  @override
  void initState() {
    super.initState();
    selectedVehicleType = widget.vehicleType ?? "Car";
    selectedLanguage = widget.language ?? "en";
    _initTts();
    _initGPS();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _simulationTimer?.cancel();
    _bannerTimer?.cancel();
    _gpsSubscription?.cancel();
    _chatController.dispose();
    _scrollController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _toFocusNode.dispose();
    _manualSpeedController.dispose();
    _tts.stop();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════
  // Calculator Control Methods
  // ═══════════════════════════════════════════════════════════════════
  void openCalculator() {
    setState(() {
      _showCalculator = true;
      _isNavigating = false;
      _calcSelectedCountry = '';
      _calcSelectedVehicle = '';
      _calcSelectedZoneType = '';
      _calcSelectedViolation = '';
      _calcResults = [];
      _calcShowResult = false;
    });
  }

  void closeCalculator() {
    setState(() {
      _showCalculator = false;
      _calcShowResult = false;
    });
  }

  // ═══════════════════════════════════════════════════════════════════
  // System Initialization & Utility Helpers
  // ═══════════════════════════════════════════════════════════════════
  void _initTts() {
    _tts = FlutterTts();
    _tts.setLanguage(selectedLanguage == "np" ? "ne-NP" : "en-US");
    _tts.setSpeechRate(0.5);
  }

  Future<void> _initGPS() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _fallbackDefaultLocation();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _fallbackDefaultLocation();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _fallbackDefaultLocation();
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      if (!mounted) return;

      setState(() {
        currentLocation = ll.LatLng(position.latitude, position.longitude);
        fromLocation = currentLocation;
        fromName = "My Location";
        _fromController.text = fromName;
        _isInitializing = false;
      });

      _safeMapMove(currentLocation!, 14.5);
      _detectCountryAndCurrency(currentLocation!);
    } catch (_) {
      _fallbackDefaultLocation();
    }
  }

  void _fallbackDefaultLocation() {
    if (!mounted) return;
    setState(() {
      currentLocation = ll.LatLng(27.7172, 85.3240);
      fromLocation = currentLocation;
      fromName = "Kathmandu Center";
      _fromController.text = fromName;
      _isInitializing = false;
    });
    _safeMapMove(currentLocation!, 13.0);
    _detectCountryAndCurrency(currentLocation!);
  }

  void _safeMapMove(ll.LatLng target, double zoom) {
    if (_isMapReady) {
      _mapController.move(target, zoom);
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // Speed Limit Detection and Verification Helpers
  // ═══════════════════════════════════════════════════════════════════
  void _calculateCurrentSpeedLimit() {
    int newLimit = 0;
    String newSource = '';
    Color newColor = const Color(0xFFC62828);

    // PRIORITY 1: Active zone overrides everything
    if (_activeZones.isNotEmpty) {
      int minLimit = _activeZones
          .map((z) => (z['speed_limit'] as num?)?.toInt() ?? 40)
          .reduce((a, b) => a < b ? a : b);

      newLimit = minLimit;
      newSource =
          _activeZones.first['name'].toString().split(' ').take(2).join(' ');

      String zoneType = _activeZones.first['type'].toString().toLowerCase();
      switch (zoneType) {
        case 'school':
          newColor = const Color(0xFFFF9800);
          break;
        case 'hospital':
          newColor = const Color(0xFFF44336);
          break;
        case 'protected':
          newColor = const Color(0xFF4CAF50);
          break;
        case 'highway':
          newColor = const Color(0xFF2196F3);
          break;
        case 'police':
          newColor = const Color(0xFF9C27B0);
          break;
        case 'religious':
          newColor = const Color(0xFF795548);
          break;
        default:
          newColor = const Color(0xFFC62828);
      }
    }
    // PRIORITY 2: Highway detection
    else if (_isNearHighway()) {
      final limits =
          _localDefaultSpeedLimits[detectedCountryCode.toLowerCase()];
      newLimit = limits?['highway'] ?? 80;
      newSource = 'Highway';
      newColor = const Color(0xFF2196F3);
    }
    // PRIORITY 3: Urban area detection
    else if (_isInUrbanArea()) {
      final limits =
          _localDefaultSpeedLimits[detectedCountryCode.toLowerCase()];
      newLimit = limits?['city'] ?? 40;
      newSource = 'Urban';
      newColor = const Color(0xFF607D8B);
    }
    // PRIORITY 4: Default rural road
    else {
      final limits =
          _localDefaultSpeedLimits[detectedCountryCode.toLowerCase()];
      newLimit = limits?['rural'] ?? 60;
      newSource = 'Rural';
      newColor = const Color(0xFF2E7D32);
    }

    if (newLimit != _displaySpeedLimit) {
      if (mounted) {
        setState(() {
          _displaySpeedLimit = newLimit;
          _speedLimitSource = newSource;
          _speedLimitColor = newColor;
        });
      }
    }
  }

  bool _isNearHighway() {
    if (_navigationLoc == null) return false;

    // 1. Text keyword search fallback (instantly flags limit if named route contains highway indicators)
    final String fLower = fromName.toLowerCase();
    final String tLower = toName.toLowerCase();
    final List<String> hwKeywords = [
      'highway',
      'expressway',
      'bypass',
      ' nh',
      ' ah',
      'national highway',
      'asian highway'
    ];
    for (var keyword in hwKeywords) {
      if (fLower.contains(keyword) || tLower.contains(keyword)) {
        return true;
      }
    }

    // 2. Check detected zones for explicit highway type
    for (var z in detectedZones) {
      String type = z['type'].toString().toLowerCase();
      if (type != 'highway') continue;

      double dist = Geolocator.distanceBetween(
        _navigationLoc!.latitude,
        _navigationLoc!.longitude,
        (z['lat'] as num).toDouble(),
        (z['lng'] as num).toDouble(),
      );
      if (dist <= 300) return true;
    }

    // 3. Proximity nodes parsing check (Local or external database)
    try {
      List<dynamic> highways = [];
      try {
        highways = DriveLegalDatabase.majorHighways;
      } catch (_) {
        highways = _localMajorHighways;
      }

      for (var hw in highways) {
        if (hw['country'].toString().toLowerCase() !=
            detectedCountryCode.toLowerCase()) {
          continue;
        }

        final List<dynamic>? path = hw['path'] as List<dynamic>?;
        if (path != null) {
          for (var node in path) {
            double nodeLat = (node['lat'] as num).toDouble();
            double nodeLng = (node['lng'] as num).toDouble();

            double dist = Geolocator.distanceBetween(
              _navigationLoc!.latitude,
              _navigationLoc!.longitude,
              nodeLat,
              nodeLng,
            );

            // True if position is within 1.5 kilometers of any highway waypoint segment node
            if (dist <= 1500) {
              return true;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Highway check error: $e');
    }

    return false;
  }

  bool _isInUrbanArea() {
    if (_navigationLoc == null) return false;

    for (var z in detectedZones) {
      String type = z['type'].toString().toLowerCase();
      if (type != 'city') continue;

      double dist = Geolocator.distanceBetween(
        _navigationLoc!.latitude,
        _navigationLoc!.longitude,
        (z['lat'] as num).toDouble(),
        (z['lng'] as num).toDouble(),
      );
      double radius = (z['radius'] as num?)?.toDouble() ?? 300.0;

      if (dist <= radius) return true;
    }
    return false;
  }

  // --- Optimized Geocoding & Autocomplete System ---
  void _onSearchTextChanged(String text, bool isFromField) {
    _isSearchingFromField = isFromField;
    if (_searchTimer?.isActive ?? false) _searchTimer!.cancel();
    if (text.trim().isEmpty) {
      if (mounted) {
        setState(() {
          _suggestions = [];
        });
      }
      return;
    }

    _searchTimer = Timer(const Duration(milliseconds: 500), () {
      _fetchSuggestions(text);
    });
  }

  Future<void> _fetchSuggestions(String text) async {
    if (!mounted) return;
    setState(() {
      _isSearching = true;
    });

    List<dynamic> localMatches = [];
    final cleanQuery = text.toLowerCase().trim();

    try {
      for (var z in DriveLegalDatabase.zones) {
        final String name = (z["name"] ?? "").toString();
        if (name.toLowerCase().contains(cleanQuery)) {
          localMatches.add({
            "display_name":
                "$name (${(z["type"] ?? "Zone").toString().toUpperCase()})",
            "lat": z["lat"].toString(),
            "lon": z["lng"].toString(),
            "is_local": true
          });
        }
      }
    } catch (_) {}

    if (_searchCache.containsKey(cleanQuery)) {
      if (mounted) {
        setState(() {
          _suggestions = [...localMatches, ..._searchCache[cleanQuery]!];
          _isSearching = false;
        });
      }
      return;
    }

    if (cleanQuery.length < 3) {
      if (mounted) {
        setState(() {
          _suggestions = localMatches;
          _isSearching = false;
        });
      }
      return;
    }

    final hasInternet = await _checkInternetConnection();
    List<dynamic> apiMatches = [];

    if (hasInternet) {
      try {
        String urlString =
            "https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(text)}&limit=8&addressdetails=1&countrycodes=np,bd,lk,th,mm,bt";
        if (currentLocation != null) {
          urlString +=
              "&lat=${currentLocation!.latitude}&lon=${currentLocation!.longitude}";
        }

        final url = Uri.parse(urlString);
        final response = await http.get(url, headers: {
          "User-Agent": "DriveLegal_App_FlutterFlow_Nominatim_Integration"
        });

        if (response.statusCode == 200) {
          final List<dynamic> apiData = json.decode(response.body);
          apiMatches = apiData;
          _searchCache[cleanQuery] = apiData;
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        List<dynamic> combinedList = [...localMatches];
        for (var item in apiMatches) {
          final String name = item["display_name"] ?? "";
          bool exists = combinedList.any((el) => el["display_name"]
              .toString()
              .toLowerCase()
              .contains(name.toLowerCase().split(',').first));
          if (!exists) {
            combinedList.add(item);
          }
        }
        _suggestions = combinedList;
        _isSearching = false;
      });
    }
  }

  void _selectSuggestion(Map<String, dynamic> suggestion) {
    final double lat = double.parse(suggestion["lat"]);
    final double lon = double.parse(suggestion["lon"]);
    final String displayName =
        suggestion["display_name"] ?? "Selected Location";

    if (mounted) {
      setState(() {
        if (_isSearchingFromField) {
          fromLocation = ll.LatLng(lat, lon);
          fromName = displayName;
          _fromController.text = displayName;
        } else {
          toLocation = ll.LatLng(lat, lon);
          toName = displayName;
          _toController.text = displayName;
        }
        _suggestions = [];
      });
    }

    _safeMapMove(ll.LatLng(lat, lon), 14.5);

    if (fromLocation != null && toLocation != null) {
      _calculateRoute();
    }
  }

  void _swapFields() {
    if (mounted) {
      setState(() {
        final tempLoc = fromLocation;
        fromLocation = toLocation;
        toLocation = tempLoc;

        final tempName = fromName;
        fromName = toName;
        toName = tempName;

        _fromController.text = fromName;
        _toController.text = toName;
      });
    }

    if (fromLocation != null && toLocation != null) {
      _calculateRoute();
    }
  }

  // --- Safe Network Connection Helper ---
  Future<bool> _checkInternetConnection() async {
    // Elegant, native compilation web check to bypass FlutterFlow's strict import stripping
    if (identical(0, 0.0)) {
      return true;
    }
    try {
      final result = await InternetAddress.lookup('dns.google').timeout(
        const Duration(seconds: 3),
      );
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // --- Route Generation (OSRM) ---
  Future<void> _calculateRoute() async {
    if (fromLocation == null || toLocation == null) return;

    if (mounted) {
      setState(() {
        _isRouting = true;
        _isScanningZones = true;
      });
    }

    try {
      final hasInternet = await _checkInternetConnection();
      if (!hasInternet) {
        _fallbackOfflineRoute();
        return;
      }

      final url = Uri.parse(
          "https://router.project-osrm.org/route/v1/driving/${fromLocation!.longitude},${fromLocation!.latitude};${toLocation!.longitude},${toLocation!.latitude}?overview=full&geometries=geojson");

      final response = await http.get(url);
      if (response.statusCode == 200 && mounted) {
        final data = json.decode(response.body);
        if (data["routes"] != null && data["routes"].isNotEmpty) {
          final route = data["routes"][0];
          final geometry = route["geometry"];
          final coordinates = geometry["coordinates"] as List<dynamic>;

          final List<ll.LatLng> points = coordinates.map((coords) {
            return ll.LatLng(coords[1], coords[0]);
          }).toList();

          setState(() {
            routePoints = points;
            routeDistanceKm = (route["distance"] as num).toDouble() / 1000.0;
            routeDurationMinutes =
                ((route["duration"] as num).toDouble() / 60.0).round();
            routeCalculated = true;
            _isRouting = false;
          });

          _generateTurnAdvisories();
          _fitCameraToRoute();
          _detectCountryAndCurrency(fromLocation!);
          _scanZones();
        } else {
          _fallbackOfflineRoute();
        }
      } else {
        _fallbackOfflineRoute();
      }
    } catch (_) {
      _fallbackOfflineRoute();
    }
  }

  void _fallbackOfflineRoute() {
    if (mounted) {
      setState(() {
        routePoints = [fromLocation!, toLocation!];
        final double distance = _calculateDistance(fromLocation!, toLocation!);
        routeDistanceKm = distance;
        routeDurationMinutes = (distance * 1.5).round();
        routeCalculated = true;
        _isRouting = false;
      });
      _generateTurnAdvisories();
      _fitCameraToRoute();
      _detectCountryAndCurrency(fromLocation!);
      _scanZones();
    }
  }

  double _calculateDistance(ll.LatLng p1, ll.LatLng p2) {
    var p = 0.017453292519943295;
    var c = math.cos;
    var a = 0.5 -
        c((p2.latitude - p1.latitude) * p) / 2 +
        c(p1.latitude * p) *
            c(p2.latitude * p) *
            (1 - c((p2.longitude - p1.longitude) * p)) /
            2;
    return 12742 * math.asin(math.sqrt(a));
  }

  void _fitCameraToRoute() {
    if (routePoints.isEmpty || !_isMapReady) return;

    double minLat = routePoints.first.latitude;
    double maxLat = routePoints.first.latitude;
    double minLng = routePoints.first.longitude;
    double maxLng = routePoints.first.longitude;

    for (var pt in routePoints) {
      if (pt.latitude < minLat) minLat = pt.latitude;
      if (pt.latitude > maxLat) maxLat = pt.latitude;
      if (pt.longitude < minLng) minLng = pt.longitude;
      if (pt.longitude > maxLng) maxLng = pt.longitude;
    }

    final center = ll.LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2);
    _safeMapMove(center, 11.5);
  }

  // --- Dynamic turn-by-turn Advisory Analyzer ---
  void _generateTurnAdvisories() {
    _turnAdvisories.clear();
    _announcedTurns.clear();
    if (routePoints.length < 3) return;

    for (int i = 0; i < routePoints.length - 2; i++) {
      ll.LatLng p1 = routePoints[i];
      ll.LatLng p2 = routePoints[i + 1];
      ll.LatLng p3 = routePoints[i + 2];

      double b1 = _calculateBearing(p1, p2);
      double b2 = _calculateBearing(p2, p3);

      double diff = b2 - b1;
      while (diff < -180) diff += 360;
      while (diff > 180) diff -= 360;

      if (diff > 25) {
        _turnAdvisories.add({
          "index": i + 1,
          "text": "Turn right ahead",
          "icon": Icons.turn_right_rounded
        });
      } else if (diff < -25) {
        _turnAdvisories.add({
          "index": i + 1,
          "text": "Turn left ahead",
          "icon": Icons.turn_left_rounded
        });
      }
    }
  }

  double _calculateBearing(ll.LatLng p1, ll.LatLng p2) {
    double lat1 = p1.latitude * math.pi / 180;
    double lat2 = p2.latitude * math.pi / 180;
    double dLng = (p2.longitude - p1.longitude) * math.pi / 180;

    double y = math.sin(dLng) * math.cos(lat2);
    double x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    return math.atan2(y, x) * 180 / math.pi;
  }

  void _updateAdvisoryDirections(int index) {
    Map<String, dynamic>? currentUpcomingTurn;
    for (var turn in _turnAdvisories) {
      int turnIdx = turn["index"] as int;
      if (turnIdx >= index && turnIdx <= index + 8) {
        currentUpcomingTurn = turn;
        break;
      }
    }

    if (currentUpcomingTurn != null) {
      if (mounted) {
        setState(() {
          _nextTurnText = currentUpcomingTurn!["text"];
          _nextTurnIcon = currentUpcomingTurn["icon"];
        });
      }

      int turnIndex = currentUpcomingTurn["index"];
      if (!_announcedTurns.contains(turnIndex)) {
        _announcedTurns.add(turnIndex);
        _speakTts(_nextTurnText, category: "navigation");
      }
    } else {
      if (mounted) {
        setState(() {
          _nextTurnText = "Proceed straight along the route";
          _nextTurnIcon = Icons.navigation_rounded;
        });
      }
    }
  }

  List<ll.LatLng> _getRenderedRoutePoints() {
    if (!_isNavigating || routePoints.isEmpty || _navigationLoc == null) {
      return routePoints;
    }

    int closestIdx = 0;
    double minDist = double.infinity;
    for (int i = 0; i < routePoints.length; i++) {
      double dist = _calculateDistance(_navigationLoc!, routePoints[i]);
      if (dist < minDist) {
        minDist = dist;
        closestIdx = i;
      }
    }
    return routePoints.sublist(closestIdx);
  }

  void _checkOffRoute(ll.LatLng pos) {
    if (routePoints.isEmpty || _isRerouting || _isRouting) return;

    double minDistance = double.infinity;
    for (var pt in routePoints) {
      double d = _calculateDistance(pos, pt);
      if (d < minDistance) {
        minDistance = d;
      }
    }

    if (minDistance > 0.150) {
      _triggerAutoReroute(pos);
    }
  }

  Future<void> _triggerAutoReroute(ll.LatLng offRouteLocation) async {
    _isRerouting = true;
    _speakTts("Rerouting, please continue straight.", category: "navigation");

    fromLocation = offRouteLocation;
    fromName = "My Location (Recalculating)";
    _fromController.text = fromName;

    await _calculateRoute();

    if (mounted) {
      setState(() {
        _isRerouting = false;
        _simulationIndex = 0;
        _navigationLoc =
            routePoints.isNotEmpty ? routePoints.first : offRouteLocation;
        _announcedApproaches.clear();
        _announcedEntries.clear();
      });
    }
  }

  // --- Dynamic Country & Currency Handler ---
  Future<void> _detectCountryAndCurrency(ll.LatLng location) async {
    try {
      final hasInternet = await _checkInternetConnection();
      if (!hasInternet) {
        _fallbackDatabaseCountry(location);
        return;
      }

      final url = Uri.parse(
          "https://nominatim.openstreetmap.org/reverse?format=json&lat=${location.latitude}&lon=${location.longitude}&zoom=5");
      final response = await http.get(url, headers: {
        "User-Agent": "DriveLegal_App_FlutterFlow_Reverse_Geocoding"
      });

      if (response.statusCode == 200 && mounted) {
        final data = json.decode(response.body);
        final address = data["address"];
        if (address != null) {
          final String cCode =
              (address["country_code"] ?? "np").toString().toLowerCase();
          _updateCountryVariables(cCode);
          return;
        }
      }
      _fallbackDatabaseCountry(location);
    } catch (_) {
      _fallbackDatabaseCountry(location);
    }
  }

  void _fallbackDatabaseCountry(ll.LatLng location) {
    final List<Map<String, dynamic>> capitals = [
      {"code": "np", "lat": 27.7172, "lng": 85.3240},
      {"code": "bd", "lat": 23.8103, "lng": 90.4125},
      {"code": "lk", "lat": 6.9271, "lng": 79.8612},
      {"code": "th", "lat": 13.7563, "lng": 100.5018},
      {"code": "mm", "lat": 19.7633, "lng": 96.0785},
      {"code": "bt", "lat": 27.4728, "lng": 89.6339},
    ];

    double nearestDist = double.infinity;
    String matchedCode = "np";

    for (var cap in capitals) {
      double dist = _calculateDistance(
          location, ll.LatLng(cap["lat"] as double, cap["lng"] as double));
      if (dist < nearestDist) {
        nearestDist = dist;
        matchedCode = cap["code"] as String;
      }
    }
    _updateCountryVariables(matchedCode);
  }

  void _updateCountryVariables(String code) {
    String currency = "NPR";
    switch (code) {
      case "np":
        currency = "NPR";
        break;
      case "bd":
        currency = "BDT";
        break;
      case "lk":
        currency = "LKR";
        break;
      case "th":
        currency = "THB";
        break;
      case "mm":
        currency = "MMK";
        break;
      case "bt":
        currency = "BTN";
        break;
      default:
        currency = "NPR";
        break;
    }

    if (mounted) {
      setState(() {
        detectedCountryCode = code;
        currencyCode = currency;
      });
    }
  }

  // --- Fast Spatial Offline Zone Identification ---
  Future<void> _scanZones() async {
    if (routePoints.isEmpty) return;

    if (mounted) {
      setState(() {
        _isScanningZones = true;
        detectedZones = [];
      });
    }

    List<Map<String, dynamic>> matchedZones = [];

    try {
      final dbZones = DriveLegalDatabase.zones;
      for (var z in dbZones) {
        final double zLat =
            z["lat"] is double ? z["lat"] : double.parse(z["lat"].toString());
        final double zLng =
            z["lng"] is double ? z["lng"] : double.parse(z["lng"].toString());
        final ll.LatLng zoneLoc = ll.LatLng(zLat, zLng);

        bool isNearRoute = false;
        int step = (routePoints.length / 100).clamp(1, 5).toInt();
        for (int i = 0; i < routePoints.length; i += step) {
          double dist = _calculateDistance(routePoints[i], zoneLoc);
          if (dist <= 1.5) {
            isNearRoute = true;
            break;
          }
        }

        if (isNearRoute) {
          matchedZones.add({
            "id": "db_${z["name"]}_${zLat}_${zLng}",
            "country": z["country"] ?? detectedCountryCode,
            "name": z["name"] ?? "Local Zone",
            "type": z["type"] ?? "city",
            "lat": zLat,
            "lng": zLng,
            "radius":
                z["radius"] != null ? (z["radius"] as num).toDouble() : 400.0,
            "speed_limit": z["speed_limit"] is int
                ? z["speed_limit"]
                : int.tryParse(z["speed_limit"].toString()) ?? 40,
            "special_rules":
                z["special_rules"] ?? "Follow legal standard limits."
          });
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        detectedZones = matchedZones;
        _isScanningZones = false;
      });
    }
  }

  // --- Real Navigation & Simulation Systems ---
  void _startNavigationMode() {
    if (routePoints.isEmpty) return;

    if (mounted) {
      setState(() {
        _isNavigating = true;
        _navigationLoc = routePoints.first;
        _currentHeading = routePoints.length > 1
            ? _calculateBearing(routePoints[0], routePoints[1]) * math.pi / 180
            : 0.0;
        _activeZones = [];
        _announcedApproaches.clear();
        _announcedEntries.clear();
        _showBanner = false;
        _showChat = false;
        _currentSpeed = 0.0;
        _manualSpeedInput = null;
        _manualSpeedController.clear();
        _selectedManualViolations.clear();
      });
    }

    _safeMapMove(_navigationLoc!, 17.0);

    if (_isSimulating) {
      _startSimulation();
    } else {
      _startLiveTracking();
    }
  }

  void _stopNavigationMode() {
    _simulationTimer?.cancel();
    _gpsSubscription?.cancel();

    if (mounted) {
      setState(() {
        _isNavigating = false;
        _showBanner = false;
        _activeZones = [];
      });
    }
    _fitCameraToRoute();
  }

  void _startLiveTracking() {
    _simulationTimer?.cancel();
    final LocationSettings locationSettings = const LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 5,
    );

    _gpsSubscription =
        Geolocator.getPositionStream(locationSettings: locationSettings)
            .listen((Position position) {
      if (!mounted) return;
      final pos = ll.LatLng(position.latitude, position.longitude);

      double headingRad = _currentHeading;
      if (position.heading > 0.0) {
        headingRad = position.heading * math.pi / 180;
      } else if (currentLocation != null) {
        double bearingDegrees = _calculateBearing(currentLocation!, pos);
        headingRad = bearingDegrees * math.pi / 180;
      }

      double speed = position.speed > 0.0 ? position.speed * 3.6 : 0.0;

      setState(() {
        _navigationLoc = pos;
        _currentHeading = headingRad;
        currentLocation = pos;
        _currentSpeed = speed;
      });
      _safeMapMove(pos, 17.0);
      _checkNavigationZones(pos, speed);
      _calculateCurrentSpeedLimit();
      _checkOffRoute(pos);
    });
  }

  void _startSimulation() {
    _gpsSubscription?.cancel();
    _simulationTimer?.cancel();
    _simulationIndex = 0;

    if (routePoints.isEmpty) return;

    int totalPoints = routePoints.length;
    int intervalMs = totalPoints < 50 ? 1500 : 800;

    _simulationTimer =
        Timer.periodic(Duration(milliseconds: intervalMs), (timer) {
      if (!mounted) return;
      if (_simulationIndex >= routePoints.length) {
        timer.cancel();
        _stopNavigationMode();
        return;
      }

      final pos = routePoints[_simulationIndex];

      double headingRad = _currentHeading;
      if (_simulationIndex < routePoints.length - 1) {
        double bearingDegrees =
            _calculateBearing(pos, routePoints[_simulationIndex + 1]);
        headingRad = bearingDegrees * math.pi / 180;
      }

      double speed = 45.0;
      if (_activeZones.isNotEmpty) {
        double limit = (_activeZones.first["speed_limit"] as num).toDouble();
        if (_simulationIndex % 5 == 0) {
          speed = limit + 15.0;
        } else {
          speed = limit - 5.0;
        }
      } else {
        speed = 55.0;
      }

      setState(() {
        _navigationLoc = pos;
        _currentHeading = headingRad;
        _simulationIndex++;
        _currentSpeed = speed;
      });

      _safeMapMove(pos, 17.0);
      _checkNavigationZones(pos, speed);
      _calculateCurrentSpeedLimit();
      _checkOffRoute(pos);
      _updateAdvisoryDirections(_simulationIndex);
    });
  }

  void _checkNavigationZones(ll.LatLng pos, double currentSpeed) {
    List<Map<String, dynamic>> active = [];
    bool overspeedTriggered = false;

    for (var zone in detectedZones) {
      double distMeters = _calculateDistance(
            pos,
            ll.LatLng(zone["lat"] as double, zone["lng"] as double),
          ) *
          1000.0;

      double radius = zone["radius"] as double;
      String id = zone["id"].toString();

      if (distMeters <= (radius * 1.5) && distMeters > radius) {
        if (!_announcedApproaches.contains(id)) {
          _announcedApproaches.add(id);
          _speakTts(
              "Approaching ${zone["name"]}. Safe Speed limit is ${zone["speed_limit"]} kilometers per hour.",
              category: "zone");
        }
      }

      if (distMeters <= radius) {
        active.add(zone);
        if (!_announcedEntries.contains(id)) {
          _announcedEntries.add(id);
          _speakTts("Entered ${zone["name"]}. Drive carefully.",
              category: "zone");
          _triggerBanner(zone);
        }

        double limit = (zone["speed_limit"] as num).toDouble();
        if (currentSpeed > limit && !overspeedTriggered) {
          overspeedTriggered = true;
          final String speedViolationKey = "${id}_overspeed_announced";
          if (!_announcedEntries.contains(speedViolationKey)) {
            _announcedEntries.add(speedViolationKey);

            int fineAmount = 1500;
            for (var v in DriveLegalDatabase.violations) {
              if (v["country"].toString().toLowerCase() ==
                      detectedCountryCode.toLowerCase() &&
                  v["violation"].toString().toLowerCase().contains("speed")) {
                fineAmount =
                    int.tryParse(v["fine_min"].toString()) ?? fineAmount;
                break;
              }
            }

            _speakTts(
                "Alert! You are overspeeding at ${currentSpeed.toStringAsFixed(0)} km/h in ${zone["name"]}. Speed limit is ${limit.toStringAsFixed(0)}. Fine generated.",
                category: "challan");
            _triggerOverspeedBanner(
                zone["name"], currentSpeed, limit, fineAmount);
          }
        }
      }
    }

    if (mounted) {
      setState(() {
        _activeZones = active;
      });
    }
    _calculateCurrentSpeedLimit();
  }

  void _triggerOverspeedBanner(
      String zoneName, double speed, double limit, int fine) {
    _bannerTimer?.cancel();
    if (mounted) {
      setState(() {
        _bannerName = "OVERSPEEDING FINE IN $zoneName";
        _bannerSpeed =
            "Speed: ${speed.toStringAsFixed(0)}/${limit.toStringAsFixed(0)} km/h • Fine: $fine $currencyCode";
        _bannerColor = const Color(0xFFD32F2F);
        _showBanner = true;
      });
    }

    _bannerTimer = Timer(const Duration(seconds: 7), () {
      if (mounted) {
        setState(() {
          _showBanner = false;
        });
      }
    });
  }

  void _triggerBanner(Map<String, dynamic> zone) {
    _bannerTimer?.cancel();
    if (mounted) {
      setState(() {
        _bannerName = zone["name"] ?? "Traffic Alert Zone";
        _bannerSpeed = "Speed: ${zone["speed_limit"]} km/h";
        _bannerColor = _getZoneColor(zone["type"] ?? "city");
        _showBanner = true;
      });
    }

    _bannerTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() {
          _showBanner = false;
        });
      }
    });
  }

  void _toggleSimulationMode() {
    if (mounted) {
      setState(() {
        _isSimulating = !_isSimulating;
      });
    }

    if (_isNavigating) {
      if (_isSimulating) {
        _startSimulation();
      } else {
        _startLiveTracking();
      }
    }
  }

  Future<void> _speakTts(String text, {String category = "navigation"}) async {
    if (_muteAll) return;
    if (category == "navigation" && _muteNavigation) return;
    if (category == "zone" && _muteZone) return;
    if (category == "challan" && _muteChallan) return;

    try {
      await _tts.speak(text);
    } catch (_) {}
  }

  // --- Strict Fuzzy Offline FAQ Matcher (Used as local fallback context matching) ---
  String? _getFaqAnswerOnly(String query) {
    final cleanQuery = query.toLowerCase().trim();
    if (cleanQuery.isEmpty) return null;

    final stopWords = {
      'the',
      'is',
      'a',
      'of',
      'in',
      'to',
      'for',
      'on',
      'at',
      'by',
      'an',
      'and',
      'or',
      'what',
      'how',
      'fine',
      'penalty',
      'can',
      'you',
      'tell',
      'i',
      'am',
      'going',
      'will',
      'be',
      'it',
      'me',
      'do',
      'does',
      'please',
      'any',
      'about',
      'have',
      'has',
      'are',
      'we',
      'my',
      'your',
      'with',
      'on',
      'there',
      'here',
      'path',
      'way',
      'road'
    };

    final queryWords = cleanQuery
        .split(RegExp(r'[^a-zA-Z0-9]+'))
        .where((word) => word.isNotEmpty && !stopWords.contains(word))
        .toList();

    if (queryWords.isEmpty) return null;

    Map<String, dynamic>? bestMatch;
    double highestMatchRatio = 0.0;

    for (var faq in DriveLegalDatabase.faqs) {
      final String faqQuestion =
          (faq["question"] ?? "").toString().toLowerCase();

      int matchCount = 0;
      for (var word in queryWords) {
        if (faqQuestion.contains(word)) {
          matchCount++;
        }
      }

      double ratio = matchCount / queryWords.length;
      bool isValidMatch = (queryWords.length == 1 && matchCount == 1) ||
          (queryWords.length > 1 && matchCount >= 2 && ratio >= 0.5);

      if (isValidMatch && ratio > highestMatchRatio) {
        highestMatchRatio = ratio;
        bestMatch = faq;
      }
    }

    if (bestMatch != null) {
      return bestMatch["answer"] as String?;
    }

    return null;
  }

  // --- GROQ AI Endpoint caller prioritized first, falls back to FAQs ---
  Future<void> _askAi() async {
    final userQuery = _chatController.text.trim();
    if (userQuery.isEmpty) return;

    if (mounted) {
      setState(() {
        _chatController.clear();
        _isAiLoading = true;
        ChatHistoryCache.messages.add({"role": "user", "text": userQuery});
      });
    }
    _scrollToBottom();

    final hasInternet = await _checkInternetConnection();
    bool apiSuccess = false;

    if (hasInternet) {
      try {
        final response = await http
            .post(
              Uri.parse("https://drivelegal-api.vercel.app/api/gemini"),
              headers: {"Content-Type": "application/json"},
              body: json.encode({
                "message": userQuery,
                "context":
                    """You are DriveLegal AI — a legally precise driving assistant for South and Southeast Asia.

LIVE DRIVER CONTEXT:
- Country: $detectedCountryCode
- Vehicle: $selectedVehicleType
- Route: $fromName → $toName
- Distance: ${routeDistanceKm.toStringAsFixed(1)} km | ETA: ${_formatDuration(routeDurationMinutes)}
- Zones on this route: ${detectedZones.isEmpty ? "None detected" : detectedZones.map((z) => "${z['name']} (${z['type']}, ${z['speed_limit']} km/h)").join(', ')}
- Active zone right now: ${_activeZones.isNotEmpty ? "${_activeZones.first['name']} — type: ${_activeZones.first['type']} — speed limit: ${_activeZones.first['speed_limit']} km/h — rules: ${_activeZones.first['special_rules']}" : "Open road, no restricted zone active"}
- Fine currency: $currencyCode
- Language: $selectedLanguage

BEHAVIOUR RULES:
1. Always answer specific to the driver's country and active zone — never give generic global answers.
2. If driver is inside school/hospital/religious/protected zone, lead with that zone's speed limit and special rules first.
3. Quote all fines in $currencyCode. Cite local law or act name if known.
4. Keep answers under 4 sentences — driver may be actively driving.
5. If asked about a zone by name that exists on their route, answer specifically about that zone not generically.
6. Respond in ${selectedLanguage == "np" ? "Nepali" : selectedLanguage == "bn" ? "Bengali" : selectedLanguage == "si" ? "Sinhala" : selectedLanguage == "th" ? "Thai" : selectedLanguage == "my" ? "Burmese" : "English"}.""",
                "history": (ChatHistoryCache.messages.length > 20
                        ? ChatHistoryCache.messages
                            .sublist(ChatHistoryCache.messages.length - 20)
                        : ChatHistoryCache.messages)
                    .toList(),
                "language": selectedLanguage,
              }),
            )
            .timeout(const Duration(seconds: 12));

        if (response.statusCode == 200 && mounted) {
          final bodyData = json.decode(response.body);
          final answer = bodyData["answer"] ?? "";
          if (answer.isNotEmpty) {
            setState(() {
              ChatHistoryCache.messages
                  .add({"role": "assistant", "text": answer});
              _isAiLoading = false;
            });
            _scrollToBottom();
            apiSuccess = true;
          }
        }
      } catch (e) {
        debugPrint("Online AI Call error: $e");
      }
    }

    // FALLBACK IF ONLINE AI CALL FAILS OR USER IS OFFLINE
    if (!apiSuccess) {
      final offlineAnswer = _getFaqAnswerOnly(userQuery);
      if (offlineAnswer != null) {
        if (mounted) {
          setState(() {
            ChatHistoryCache.messages
                .add({"role": "assistant", "text": offlineAnswer});
            _isAiLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            ChatHistoryCache.messages.add({
              "role": "assistant",
              "text": hasInternet
                  ? "AI services are currently unavailable. Please search specific localized rules."
                  : "Database search completed offline. No matching local driving records found."
            });
            _isAiLoading = false;
          });
        }
      }
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // --- Fine Schedule Computations ---
  List<Map<String, dynamic>> _getActiveChallans() {
    List<Map<String, dynamic>> matchedViolations = [];
    final currentType =
        _activeZones.isNotEmpty ? _activeZones.first["type"] : "city";

    for (var violation in DriveLegalDatabase.violations) {
      final isCountryMatch = violation["country"].toString().toLowerCase() ==
          detectedCountryCode.toLowerCase();
      final isZoneMatch = violation["zone_type"].toString().toLowerCase() ==
          currentType.toString().toLowerCase();
      final isVehicleMatch = violation["vehicle_type"]
                  .toString()
                  .toLowerCase() ==
              selectedVehicleType.toLowerCase() ||
          violation["vehicle_type"].toString().toLowerCase() == "all vehicles";

      if (isCountryMatch &&
          (isZoneMatch || currentType == "city") &&
          isVehicleMatch) {
        matchedViolations.add(violation);
      }
    }

    return matchedViolations;
  }

  Color _getZoneColor(String type) {
    switch (type.toLowerCase()) {
      case "school":
        return const Color(0xFFFF9800);
      case "hospital":
        return const Color(0xFFF44336);
      case "protected":
        return const Color(0xFF4CAF50);
      case "highway":
        return const Color(0xFF2196F3);
      case "police":
        return const Color(0xFF9C27B0);
      case "religious":
        return const Color(0xFF795548);
      case "city":
      default:
        return const Color(0xFF607D8B);
    }
  }

  Map<String, int> _getZoneCounts() {
    Map<String, int> counts = {};
    for (var zone in detectedZones) {
      String t = zone["type"] ?? "city";
      counts[t] = (counts[t] ?? 0) + 1;
    }
    return counts;
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) return "${minutes}m";
    final int hours = minutes ~/ 60;
    final int remaining = minutes % 60;
    return "${hours}h ${remaining}m";
  }

  // --- Map Overlay Markers ---
  List<Marker> _getMapMarkers() {
    List<Marker> list = [];

    if (_isNavigating && _navigationLoc != null) {
      list.add(Marker(
        point: _navigationLoc!,
        width: 45,
        height: 45,
        child: Transform.rotate(
          angle: _currentHeading - (math.pi / 4),
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFF2196F3),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))
              ],
            ),
            child: const Center(
              child: Icon(Icons.navigation, color: Colors.white, size: 24),
            ),
          ),
        ),
      ));
    } else {
      if (fromLocation != null) {
        list.add(Marker(
          point: fromLocation!,
          width: 40,
          height: 40,
          child:
              const Icon(Icons.my_location, color: Color(0xFF4CAF50), size: 32),
        ));
      }
      if (toLocation != null) {
        list.add(Marker(
          point: toLocation!,
          width: 40,
          height: 40,
          child:
              const Icon(Icons.location_on, color: Color(0xFFF44336), size: 36),
        ));
      }
    }

    for (var zone in detectedZones) {
      final double zLat = zone["lat"];
      final double zLng = zone["lng"];
      list.add(Marker(
        point: ll.LatLng(zLat, zLng),
        width: 32,
        height: 32,
        child: GestureDetector(
          onTap: () {
            _speakTts(
                "${zone["name"]}. Safe speed speed limit is ${zone["speed_limit"]} speed limit.",
                category: "zone");
          },
          child: Container(
            decoration: BoxDecoration(
              color: _getZoneColor(zone["type"] ?? "city").withOpacity(0.9),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Center(
              child: Icon(
                zone["type"] == "school"
                    ? Icons.school
                    : zone["type"] == "hospital"
                        ? Icons.local_hospital
                        : Icons.warning,
                color: Colors.white,
                size: 14,
              ),
            ),
          ),
        ),
      ));
    }

    return list;
  }

  Widget _buildMuteChip(String label, bool isMuted, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isMuted ? const Color(0xFFFFEBEE) : const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isMuted ? const Color(0xFFEF9A9A) : const Color(0xFFA5D6A7),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color:
                  isMuted ? const Color(0xFFC62828) : const Color(0xFF2E7D32),
              size: 11,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color:
                    isMuted ? const Color(0xFFC62828) : const Color(0xFF2E7D32),
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Normalize zone type from UI (e.g., "School Zone" -> "school")
  String _normalizeZoneType(String uiZoneType) {
    String cleaned = uiZoneType.toLowerCase().replaceAll(' zone', '');
    if (cleaned == 'protected area') return 'protected';
    if (cleaned == 'religious site') return 'religious';
    return cleaned;
  }

  List<Map<String, dynamic>> _getFilteredViolations() {
    return DriveLegalDatabase.violations.where((v) {
      // 1. Country match (case‑insensitive full name)
      bool countryMatch = v['country'].toString().toLowerCase() ==
          _calcSelectedCountry.toLowerCase();

      // 2. Vehicle match
      bool vehicleMatch = v['vehicle_type'] == 'All Vehicles' ||
          v['vehicle_type'].toString().toLowerCase() ==
              _calcSelectedVehicle.toLowerCase();

      // 3. Zone match – critical fix: treat database "All" as wildcard
      bool zoneMatch;
      if (_calcSelectedZoneType == 'All Zones') {
        zoneMatch = true;
      } else {
        String dbZone = v['zone_type'].toString().toLowerCase();
        if (dbZone == 'all') {
          zoneMatch = true; // matches any specific zone
        } else {
          String normalizedSelected = _normalizeZoneType(_calcSelectedZoneType);
          zoneMatch = dbZone == normalizedSelected;
        }
      }

      return countryMatch && vehicleMatch && zoneMatch;
    }).toList();
  }

  String _getSeverityLevel(int fineAmount) {
    if (fineAmount >= 5000) return 'HIGH';
    if (fineAmount >= 2000) return 'MEDIUM';
    return 'LOW';
  }

  Color _getSeverityColor(String level) {
    switch (level) {
      case 'HIGH':
        return const Color(0xFFC62828);
      case 'MEDIUM':
        return const Color(0xFFE65100);
      default:
        return const Color(0xFF2E7D32);
    }
  }

  Widget _buildStepLabel(String number, String label) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
              color: Color(0xFF1565C0), shape: BoxShape.circle),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
            decoration: TextDecoration.none,
          ),
        ),
      ],
    );
  }

  Widget _buildCalculatorHeader() {
    bool isFrontPage = toName.isEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: Color(0xFF1565C0),
        boxShadow: [
          BoxShadow(
              color: Color(0x29000000), blurRadius: 8, offset: Offset(0, 3))
        ],
      ),
      child: Row(
        children: [
          if (!isFrontPage)
            InkWell(
              onTap: closeCalculator,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                    const Icon(Icons.arrow_back, color: Colors.white, size: 20),
              ),
            )
          else
            // On the front page, show a Map icon button to switch to route planning
            InkWell(
              onTap: () {
                setState(() {
                  _showCalculator = false;
                  toName = " "; // Transition to route planner view
                });
                Future.delayed(const Duration(milliseconds: 100), () {
                  if (mounted) {
                    _toFocusNode.requestFocus();
                  }
                });
              },
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.map_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          const SizedBox(width: 12),
          const Icon(Icons.calculate, color: Colors.white, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Challan Calculator',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none,
                  ),
                ),
                Text(
                  isFrontPage
                      ? 'Tap Map icon on left to navigate'
                      : 'Calculate traffic fines instantly',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // STEP 1 — Country
          _buildStepLabel('1', 'Select Country'),
          const SizedBox(height: 10),
          _buildCountrySelector(),
          const SizedBox(height: 20),

          // STEP 2 — Vehicle
          if (_calcSelectedCountry.isNotEmpty) ...[
            _buildStepLabel('2', 'Select Vehicle Type'),
            const SizedBox(height: 10),
            _buildVehicleSelector(),
            const SizedBox(height: 20),
          ],

          // STEP 3 — Zone
          if (_calcSelectedVehicle.isNotEmpty) ...[
            _buildStepLabel('3', 'Select Zone Type'),
            const SizedBox(height: 10),
            _buildZoneTypeSelector(),
            const SizedBox(height: 20),
          ],

          // STEP 4 — Violation
          if (_calcSelectedZoneType.isNotEmpty) ...[
            _buildStepLabel('4', 'Select Violation'),
            const SizedBox(height: 10),
            _buildViolationSelector(),
            const SizedBox(height: 20),
          ],

          // RESULT
          if (_calcShowResult && _calcResults.isNotEmpty) ...[
            _buildResultCard(),
          ],

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildCountrySelector() {
    final countries = [
      {'name': 'Nepal', 'flag': '🇳🇵', 'currency': 'NPR'},
      {'name': 'Bangladesh', 'flag': '🇧🇩', 'currency': 'BDT'},
      {'name': 'Sri Lanka', 'flag': '🇱🇰', 'currency': 'LKR'},
      {'name': 'Thailand', 'flag': '🇹🇭', 'currency': 'THB'},
      {'name': 'Myanmar', 'flag': '🇲🇲', 'currency': 'MMK'},
      {'name': 'Bhutan', 'flag': '🇧🇹', 'currency': 'BTN'},
    ];

    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: countries.length,
        itemBuilder: (context, index) {
          final country = countries[index];
          final isSelected = _calcSelectedCountry == country['name'];

          return GestureDetector(
            onTap: () {
              setState(() {
                _calcSelectedCountry = country['name']!;
                _calcCurrency = country['currency']!;
                _calcSelectedVehicle = '';
                _calcSelectedZoneType = '';
                _calcSelectedViolation = '';
                _calcShowResult = false;
              });
            },
            child: Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF1565C0) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF1565C0)
                      : const Color(0xFFE0E0E0),
                  width: 1.5,
                ),
                boxShadow: isSelected
                    ? const [
                        BoxShadow(
                            color: Color(0x331565C0),
                            blurRadius: 8,
                            offset: Offset(0, 3))
                      ]
                    : const [
                        BoxShadow(
                            color: Color(0x0F000000),
                            blurRadius: 4,
                            offset: Offset(0, 2))
                      ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(country['flag']!, style: const TextStyle(fontSize: 26)),
                  const SizedBox(height: 4),
                  Text(
                    country['name']!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.black87,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    country['currency']!,
                    style: TextStyle(
                      fontSize: 10,
                      color: isSelected ? Colors.white70 : Colors.black45,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildVehicleSelector() {
    final vehicles = [
      {'name': 'Car', 'icon': '🚗', 'value': 'Four-Wheeler'},
      {'name': 'Motorcycle', 'icon': '🏍️', 'value': 'Two-Wheeler'},
      {'name': 'Truck', 'icon': '🚛', 'value': 'Commercial'},
      {'name': 'All', 'icon': '🚦', 'value': 'All Vehicles'},
    ];

    return Row(
      children: vehicles.map((vehicle) {
        final isSelected = _calcSelectedVehicle == vehicle['value'];
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _calcSelectedVehicle = vehicle['value']!;
                _calcSelectedZoneType = '';
                _calcSelectedViolation = '';
                _calcShowResult = false;
              });
            },
            child: Container(
              margin: EdgeInsets.only(right: vehicle == vehicles.last ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF1565C0) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF1565C0)
                      : const Color(0xFFE0E0E0),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  Text(vehicle['icon']!, style: const TextStyle(fontSize: 22)),
                  const SizedBox(height: 4),
                  Text(
                    vehicle['name']!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.black87,
                      decoration: TextDecoration.none,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildZoneTypeSelector() {
    final zones = [
      {
        'name': 'All Zones',
        'icon': Icons.public,
        'color': const Color(0xFF607D8B)
      },
      {
        'name': 'School Zone',
        'icon': Icons.school,
        'color': const Color(0xFFFF9800)
      },
      {
        'name': 'Hospital Zone',
        'icon': Icons.local_hospital,
        'color': const Color(0xFFF44336)
      },
      {
        'name': 'Highway',
        'icon': Icons.speed,
        'color': const Color(0xFF2196F3)
      },
      {
        'name': 'Protected Area',
        'icon': Icons.park,
        'color': const Color(0xFF4CAF50)
      },
      {
        'name': 'Religious Site',
        'icon': Icons.temple_hindu,
        'color': const Color(0xFF795548)
      },
      {
        'name': 'City',
        'icon': Icons.location_city,
        'color': const Color(0xFF9C27B0)
      },
    ];

    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: zones.map((zone) {
        final isSelected = _calcSelectedZoneType == zone['name'];
        final Color color = zone['color'] as Color;

        return GestureDetector(
          onTap: () {
            setState(() {
              _calcSelectedZoneType = zone['name'] as String;
              _calcSelectedViolation = '';
              _calcShowResult = false;
            });
          },
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            decoration: BoxDecoration(
              color: isSelected ? color : color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(
                color: isSelected ? color : color.withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  zone['icon'] as IconData,
                  size: 14.0,
                  color: isSelected ? Colors.white : color,
                ),
                const SizedBox(width: 6.0),
                Text(
                  zone['name'] as String,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : color,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildViolationSelector() {
    final violations = _getFilteredViolations();

    if (violations.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFFCC02)),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline, color: Color(0xFFE65100), size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'No violations found for this combination. Try selecting All Zones.',
                style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFFE65100),
                    decoration: TextDecoration.none),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: violations.map((v) {
        final isSelected = _calcSelectedViolation == v['violation'];
        final severity = _getSeverityLevel((v['fine_min'] as num).toInt());
        final severityColor = _getSeverityColor(severity);

        return GestureDetector(
          onTap: () {
            setState(() {
              _calcSelectedViolation = v['violation'].toString();
              _calcResults = [v];
              _calcShowResult = true;
            });
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFE3F2FD) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF1565C0)
                    : const Color(0xFFEEEEEE),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x0F000000),
                    blurRadius: 4,
                    offset: Offset(0, 2))
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v['violation'].toString(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        v['vehicle_type'].toString(),
                        style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black45,
                            decoration: TextDecoration.none),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$_calcCurrency ${v['fine_min']}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1565C0),
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: severityColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        severity,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: severityColor,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildResultCard() {
    if (_calcResults.isEmpty) return const SizedBox.shrink();

    final v = _calcResults.first;
    final fineMin = (v['fine_min'] as num).toInt();
    final fineMax = (v['fine_max'] as num).toInt();
    final severity = _getSeverityLevel(fineMin);
    final severityColor = _getSeverityColor(severity);
    final hasFineRange = fineMax > fineMin;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color(0x441565C0), blurRadius: 12, offset: Offset(0, 6))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.gavel, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Fine Calculation Result',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.none,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: severityColor,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(
                  severity,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 16),
          Text(
            v['violation'].toString(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$_calcSelectedCountry • ${v['zone_type']} • ${v['vehicle_type']}',
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                decoration: TextDecoration.none),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                Text(
                  hasFineRange
                      ? '$_calcCurrency $fineMin - $fineMax'
                      : '$_calcCurrency $fineMin',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    decoration: TextDecoration.none,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Applicable Fine Amount',
                  style: TextStyle(
                      color: Colors.white60,
                      fontSize: 11,
                      decoration: TextDecoration.none),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.menu_book, color: Colors.white70, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  v['law_reference'].toString(),
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      decoration: TextDecoration.none),
                ),
              ),
            ],
          ),
          if (v['notes'] != null && v['notes'].toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: Colors.white70, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    v['notes'].toString(),
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        decoration: TextDecoration.none),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _calcSelectedViolation = '';
                  _calcResults = [];
                  _calcShowResult = false;
                });
              },
              icon: const Icon(Icons.refresh, color: Colors.white, size: 16),
              label: const Text(
                'Calculate Another Fine',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.none),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white54, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String getCountryFlagAndName(String code) {
      switch (code.toLowerCase()) {
        case 'np':
          return '🇳🇵 Nepal';
        case 'bd':
          return '🇧🇩 Bangladesh';
        case 'lk':
          return '🇱🇰 Sri Lanka';
        case 'th':
          return '🇹🇭 Thailand';
        case 'mm':
          return '🇲🇲 Myanmar';
        case 'bt':
          return '🇧🇹 Bhutan';
        default:
          return '🗺️ Global';
      }
    }

    Widget _buildLanguageChip(String label, String code) {
      final isSelected = selectedLanguage == code;
      return GestureDetector(
        onTap: () {
          setState(() {
            selectedLanguage = code;
            _tts.setLanguage(code == "np" ? "ne-NP" : "en-US");
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1A73E8) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF1A73E8)
                  : const Color(0xFFE0E0E0),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.black54,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.none,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    bool showOnboarding = toName.isEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Stack(
          children: [
            // 1. CALCULATOR MODE (Front Page of the App by Default)
            if (_showCalculator) ...[
              Positioned.fill(
                child: Container(color: Colors.white),
              ),
              Positioned.fill(
                child: SafeArea(
                  child: Column(
                    children: [
                      _buildCalculatorHeader(),
                      Expanded(child: _buildCalculatorBody()),
                    ],
                  ),
                ),
              ),
            ],

            // 2. CORE MAP VIEW
            if (!_showCalculator)
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter:
                      currentLocation ?? const ll.LatLng(27.7172, 85.3240),
                  initialZoom: 13.5,
                  onMapReady: () {
                    _isMapReady = true;
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.drivelegal.app',
                  ),
                  if (routePoints.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _getRenderedRoutePoints(),
                          color: const Color(0xFF1A73E8),
                          strokeWidth: 5.5,
                        ),
                      ],
                    ),
                  MarkerLayer(markers: _getMapMarkers()),
                ],
              ),

            // 3. PLANNING SCREEN OVERLAY
            if (!_showCalculator && !_isNavigating && !showOnboarding) ...[
              Positioned(
                top: 10,
                left: 10,
                right: 10,
                child: Card(
                  color: Colors.white,
                  elevation: 4,
                  shadowColor: const Color(0x1F000000),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "DriveLegal",
                              style: TextStyle(
                                color: Color(0xFF1A73E8),
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.none,
                              ),
                            ),
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: openCalculator,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1565C0)
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.calculate,
                                      color: Color(0xFF1565C0),
                                      size: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE3F2FD),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    currencyCode,
                                    style: const TextStyle(
                                      color: Color(0xFF1A73E8),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                  color: Color(0xFF4CAF50),
                                  shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _fromController,
                                style: const TextStyle(
                                    color: Colors.black87, fontSize: 14),
                                onChanged: (val) =>
                                    _onSearchTextChanged(val, true),
                                decoration: const InputDecoration(
                                  hintText: "Enter departure source...",
                                  hintStyle: TextStyle(
                                      color: Colors.black38, fontSize: 13),
                                  border: InputBorder.none,
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: 4),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              height: 1,
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                      color: Color(0xFFE0E0E0),
                                      width: 1,
                                      style: BorderStyle.solid),
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: GestureDetector(
                                onTap: _swapFields,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                          color: Colors.black12,
                                          blurRadius: 4,
                                          offset: Offset(0, 2))
                                    ],
                                  ),
                                  child: const Icon(Icons.swap_vert,
                                      color: Color(0xFF1A73E8), size: 20),
                                ),
                              ),
                            )
                          ],
                        ),
                        Row(
                          children: [
                            const Icon(Icons.location_on,
                                color: Color(0xFFF44336), size: 16),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _toController,
                                focusNode: _toFocusNode,
                                style: const TextStyle(
                                    color: Colors.black87, fontSize: 14),
                                onChanged: (val) =>
                                    _onSearchTextChanged(val, false),
                                decoration: const InputDecoration(
                                  hintText: "Search legal destination...",
                                  hintStyle: TextStyle(
                                      color: Colors.black38, fontSize: 13),
                                  border: InputBorder.none,
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: 4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _buildSuggestionsDropdown(),
              if (routeCalculated)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20)),
                      boxShadow: [
                        BoxShadow(
                            color: Color(0x1F000000),
                            blurRadius: 10,
                            offset: Offset(0, -2))
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                              color: const Color(0xFFE0E0E0),
                              borderRadius: BorderRadius.circular(2)),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "${fromName.split(',').first} → ${toName.split(',').first}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    routeDistanceKm.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1A73E8),
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                  const Text("km",
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.black45,
                                          decoration: TextDecoration.none)),
                                ],
                              ),
                            ),
                            Container(
                                width: 1,
                                height: 30,
                                color: const Color(0xFFEEEEEE)),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    _formatDuration(routeDurationMinutes),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2E7D32),
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                  const Text("est. time",
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.black45,
                                          decoration: TextDecoration.none)),
                                ],
                              ),
                            ),
                            Container(
                                width: 1,
                                height: 30,
                                color: const Color(0xFFEEEEEE)),
                            Expanded(
                              child: Column(
                                children: [
                                  _isScanningZones
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Color(0xFFE65100)),
                                        )
                                      : Text(
                                          "${detectedZones.length}",
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFFE65100),
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                  const Text("zones",
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.black45,
                                          decoration: TextDecoration.none)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(16)),
                          child: Text(
                            "${getCountryFlagAndName(detectedCountryCode)}  •  $currencyCode",
                            style: const TextStyle(
                                color: Color(0xFF2E7D32),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                decoration: TextDecoration.none),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _startNavigationMode,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1A73E8),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            child: const Text(
                              "START NAVIGATION WITH LEGAL ALERTS",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],

            // 4. NAVIGATION DASHBOARD OVERLAY
            if (!_showCalculator && _isNavigating && !showOnboarding) ...[
              Positioned(
                top: 10,
                left: 10,
                right: 10,
                child: Card(
                  color: Colors.white,
                  elevation: 4,
                  shadowColor: const Color(0x1F000000),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: _stopNavigationMode,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4,
                                    offset: Offset(0, 2))
                              ],
                            ),
                            child: const Icon(Icons.arrow_back,
                                color: Color(0xFF1A73E8), size: 20),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                toName.split(',').first,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: _isSimulating
                                          ? const Color(0xFFFF9800)
                                          : const Color(0xFF4CAF50),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _isSimulating ? "Simulation" : "GPS Active",
                                    style: const TextStyle(
                                        color: Colors.black45,
                                        fontSize: 10,
                                        decoration: TextDecoration.none),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 32,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isSimulating
                                  ? const Color(0xFF1A73E8)
                                  : const Color(0xFFFF9800),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                            ),
                            onPressed: _toggleSimulationMode,
                            child: Text(
                              _isSimulating ? "Use Live GPS" : "Simulate",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.none),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Dynamic Speed Limit Road Sign Circle (STEP 6)
              if (_displaySpeedLimit > 0)
                Positioned(
                  top: 115,
                  left: 16,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          )
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: _speedLimitColor,
                                width: 3.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                '$_displaySpeedLimit',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _speedLimitSource.length > 7
                                ? '${_speedLimitSource.substring(0, 7)}...'
                                : _speedLimitSource,
                            style: const TextStyle(
                              fontSize: 8,
                              color: Colors.black45,
                              fontWeight: FontWeight.w500,
                              decoration: TextDecoration.none,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              Builder(
                builder: (context) {
                  final activeChallans = _getActiveChallans();

                  final double activeLimit = _displaySpeedLimit > 0
                      ? _displaySpeedLimit.toDouble()
                      : (_activeZones.isNotEmpty
                          ? (_activeZones.first["speed_limit"] as num)
                              .toDouble()
                          : 40.0);

                  double testSpeed = _manualSpeedInput ?? _currentSpeed;
                  bool isOverspeeding = testSpeed > activeLimit;
                  int overspeedFine = 0;
                  if (isOverspeeding) {
                    overspeedFine = 1500;
                    for (var v in DriveLegalDatabase.violations) {
                      if (v["country"].toString().toLowerCase() ==
                              detectedCountryCode.toLowerCase() &&
                          v["violation"]
                              .toString()
                              .toLowerCase()
                              .contains("speed")) {
                        overspeedFine =
                            int.tryParse(v["fine_min"].toString()) ??
                                overspeedFine;
                        break;
                      }
                    }
                  }

                  int selectedViolationsTotal = 0;
                  for (var challan in activeChallans) {
                    final String name = challan["violation"] ?? "";
                    if (_selectedManualViolations.contains(name)) {
                      selectedViolationsTotal +=
                          int.tryParse(challan["fine_min"].toString()) ?? 0;
                    }
                  }

                  int grandTotal = selectedViolationsTotal +
                      (isOverspeeding ? overspeedFine : 0);

                  return Positioned(
                    top: 80,
                    right: 15,
                    child: Container(
                      width: 210,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x1F000000),
                              blurRadius: 10,
                              offset: Offset(0, 4))
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _calcExpanded = !_calcExpanded;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Row(
                                children: [
                                  const Text("🚗",
                                      style: TextStyle(
                                          fontSize: 16,
                                          decoration: TextDecoration.none)),
                                  const SizedBox(width: 6),
                                  const Expanded(
                                    child: Text(
                                      "Challan Calc",
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                          decoration: TextDecoration.none),
                                    ),
                                  ),
                                  if (grandTotal > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                          color: const Color(0xFFFFEBEE),
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                      child: Text(
                                        "$grandTotal $currencyCode",
                                        style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFFC62828),
                                            decoration: TextDecoration.none),
                                      ),
                                    ),
                                  Icon(
                                      _calcExpanded
                                          ? Icons.keyboard_arrow_up
                                          : Icons.keyboard_arrow_down,
                                      color: Colors.black45,
                                      size: 16),
                                ],
                              ),
                            ),
                          ),
                          if (_calcExpanded) ...[
                            const Divider(color: Color(0xFFEEEEEE), height: 1),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Zone Limit: $_displaySpeedLimit km/h',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.black54,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                  Text(
                                    "My Speed: ${_currentSpeed.toStringAsFixed(0)} km/h",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: _currentSpeed > activeLimit
                                          ? const Color(0xFFD32F2F)
                                          : const Color(0xFF2E7D32),
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              child: Container(
                                height: 32,
                                decoration: BoxDecoration(
                                    color: const Color(0xFFF5F5F5),
                                    borderRadius: BorderRadius.circular(6)),
                                child: TextField(
                                  controller: _manualSpeedController,
                                  keyboardType: TextInputType.number,
                                  style: const TextStyle(
                                      color: Colors.black87, fontSize: 11),
                                  onChanged: (val) {
                                    setState(() {
                                      _manualSpeedInput = double.tryParse(val);
                                    });
                                  },
                                  decoration: const InputDecoration(
                                    hintText: "Enter manual speed...",
                                    hintStyle: TextStyle(
                                        color: Colors.black38, fontSize: 10),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 8),
                                  ),
                                ),
                              ),
                            ),
                            if (isOverspeeding)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                      color: const Color(0xFFFFEBEE),
                                      borderRadius: BorderRadius.circular(6)),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        "Overspeeding Fine",
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: Color(0xFFC62828),
                                            fontWeight: FontWeight.bold,
                                            decoration: TextDecoration.none),
                                      ),
                                      Text(
                                        "$overspeedFine $currencyCode",
                                        style: const TextStyle(
                                            fontSize: 10,
                                            color: Color(0xFFC62828),
                                            fontWeight: FontWeight.bold,
                                            decoration: TextDecoration.none),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            const Divider(color: Color(0xFFEEEEEE), height: 1),
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              child: Text(
                                "Manual Rules Select:",
                                style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black45,
                                    decoration: TextDecoration.none),
                              ),
                            ),
                            if (activeChallans.isNotEmpty)
                              Container(
                                constraints:
                                    const BoxConstraints(maxHeight: 120),
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  itemCount: activeChallans.length,
                                  itemBuilder: (context, idx) {
                                    final challan = activeChallans[idx];
                                    final String name =
                                        challan["violation"] ?? "Violation";
                                    final bool isSelected =
                                        _selectedManualViolations
                                            .contains(name);
                                    return GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          if (isSelected) {
                                            _selectedManualViolations
                                                .remove(name);
                                          } else {
                                            _selectedManualViolations.add(name);
                                          }
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        color: isSelected
                                            ? const Color(0xFFE8F5E9)
                                            : Colors.transparent,
                                        child: Row(
                                          children: [
                                            Icon(
                                              isSelected
                                                  ? Icons.check_box
                                                  : Icons
                                                      .check_box_outline_blank,
                                              size: 14,
                                              color: isSelected
                                                  ? const Color(0xFF2E7D32)
                                                  : Colors.black38,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                    fontSize: 10,
                                                    color: Colors.black87,
                                                    decoration:
                                                        TextDecoration.none),
                                              ),
                                            ),
                                            Text(
                                              "${challan["fine_min"]} $currencyCode",
                                              style: const TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.black54,
                                                  decoration:
                                                      TextDecoration.none),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                            else
                              const Padding(
                                padding: EdgeInsets.all(10),
                                child: Text(
                                  "No database records for this vehicle/area.",
                                  style: TextStyle(
                                      fontSize: 9,
                                      color: Colors.black45,
                                      decoration: TextDecoration.none),
                                ),
                              ),
                            const Divider(color: Color(0xFFEEEEEE), height: 1),
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              child: Text(
                                "Voice Alerts Controls:",
                                style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black45,
                                    decoration: TextDecoration.none),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                  left: 10, right: 10, bottom: 8),
                              child: Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: [
                                  _buildMuteChip("All", _muteAll, () {
                                    setState(() => _muteAll = !_muteAll);
                                  }),
                                  _buildMuteChip("Challan", _muteChallan, () {
                                    setState(
                                        () => _muteChallan = !_muteChallan);
                                  }),
                                  _buildMuteChip("Zone", _muteZone, () {
                                    setState(() => _muteZone = !_muteZone);
                                  }),
                                  _buildMuteChip("Nav", _muteNavigation, () {
                                    setState(() =>
                                        _muteNavigation = !_muteNavigation);
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (_showBanner)
                Positioned(
                  top: 145,
                  left: 15,
                  right: 15,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border(
                          left: BorderSide(color: _bannerColor, width: 4)),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x1F000000),
                            blurRadius: 8,
                            offset: Offset(0, 3))
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(
                                color: const Color(0xFFC62828), width: 3.5),
                          ),
                          child: Center(
                            child: Text(
                              _bannerSpeed.replaceAll(RegExp(r'[^0-9]'), ''),
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black,
                                  decoration: TextDecoration.none),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _bannerName,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                    decoration: TextDecoration.none),
                              ),
                              const Text(
                                "Speed Limit Active",
                                style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.black45,
                                    decoration: TextDecoration.none),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close,
                              color: Colors.black45, size: 20),
                          onPressed: () {
                            setState(() {
                              _showBanner = false;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      color: _activeZones.isNotEmpty
                          ? _getZoneColor(_activeZones.first["type"] ?? "city")
                              .withOpacity(0.95)
                          : const Color(0xFF37474F),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                    _activeZones.isNotEmpty
                                        ? Icons.warning_amber_rounded
                                        : Icons.gavel,
                                    color: Colors.white,
                                    size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _activeZones.isNotEmpty
                                        ? "Inside: ${_activeZones.first["name"]}"
                                        : "Standard City Regulations",
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        decoration: TextDecoration.none),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _activeZones.isNotEmpty
                                  ? "Speed limit is ${_activeZones.first["speed_limit"]} km/h. Drive safely."
                                  : "Follow base speed safety profiles.",
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 12,
                                  decoration: TextDecoration.none),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _showChat = !_showChat;
                              });
                              if (_showChat) _scrollToBottom();
                            },
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: const Color(0xFFE2E8F0), width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.06),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3))
                                ],
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.chat_bubble_outline_rounded,
                                      color: Color(0xFF1A73E8), size: 18),
                                  SizedBox(width: 8),
                                  Text(
                                    "Legal AI Chat",
                                    style: TextStyle(
                                        color: Color(0xFF1A73E8),
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.3,
                                        decoration: TextDecoration.none),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: _stopNavigationMode,
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFEF4444),
                                      Color(0xFFDC2626)
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                      color: const Color(0xFFDC2626)
                                          .withOpacity(0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4))
                                ],
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.cancel_rounded,
                                      color: Colors.white, size: 18),
                                  SizedBox(width: 8),
                                  Text(
                                    "Exit Driving",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.3,
                                        decoration: TextDecoration.none),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              ),
              if (_showChat)
                Positioned(
                  bottom: 60,
                  left: 10,
                  right: 10,
                  top: 140,
                  child: Card(
                    color: Colors.white,
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                    color: Color(0xFF1A73E8),
                                    shape: BoxShape.circle),
                                child: const Center(
                                    child: Icon(Icons.assistant,
                                        color: Colors.white, size: 16)),
                              ),
                              const SizedBox(width: 8),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Traffic Assistant",
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                        decoration: TextDecoration.none),
                                  ),
                                  Text(
                                    "Powered by Groq AI",
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.black45,
                                        decoration: TextDecoration.none),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.keyboard_arrow_down,
                                    color: Colors.black45),
                                onPressed: () {
                                  setState(() {
                                    _showChat = false;
                                  });
                                },
                              ),
                            ],
                          ),
                          const Divider(height: 10),
                          Expanded(
                            child: ListView.builder(
                              controller: _scrollController,
                              itemCount: ChatHistoryCache.messages.length,
                              itemBuilder: (context, index) {
                                final msg = ChatHistoryCache.messages[index];
                                final isUser = msg["role"] == "user";
                                return Align(
                                  alignment: isUser
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Container(
                                    margin:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isUser
                                          ? const Color(0xFF1A73E8)
                                          : const Color(0xFFF0F4FF),
                                      border: isUser
                                          ? null
                                          : const Border(
                                              left: BorderSide(
                                                  color: Color(0xFF1A73E8),
                                                  width: 3)),
                                      borderRadius: isUser
                                          ? const BorderRadius.only(
                                              topLeft: Radius.circular(16),
                                              topRight: Radius.circular(16),
                                              bottomLeft: Radius.circular(16),
                                              bottomRight: Radius.circular(4))
                                          : const BorderRadius.only(
                                              topLeft: Radius.circular(4),
                                              topRight: Radius.circular(16),
                                              bottomLeft: Radius.circular(16),
                                              bottomRight: Radius.circular(16)),
                                    ),
                                    child: Text(
                                      msg["text"] ?? "",
                                      style: TextStyle(
                                          color: isUser
                                              ? Colors.white
                                              : Colors.black87,
                                          fontSize: 12.5,
                                          decoration: TextDecoration.none),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          if (_isAiLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Spacer(),
                                  SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFF1A73E8))),
                                  SizedBox(width: 10),
                                  Text(
                                    "Consulting local penal code databases...",
                                    style: TextStyle(
                                        color: Colors.black54,
                                        fontSize: 11,
                                        decoration: TextDecoration.none),
                                  ),
                                  Spacer(),
                                ],
                              ),
                            ),
                          const SizedBox(height: 6),
                          if (toName.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(20)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.location_on,
                                        color: Color(0xFF2E7D32), size: 12),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        _activeZones.isNotEmpty
                                            ? "Active: ${_activeZones.first['name']} • ${_activeZones.first['speed_limit']} km/h"
                                            : "Route: ${fromName.split(',').first} → ${toName.split(',').first}",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 10,
                                            color: Color(0xFF2E7D32),
                                            fontWeight: FontWeight.w600,
                                            decoration: TextDecoration.none),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0F4FF),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                        color: const Color(0xFFE0E0E0),
                                        width: 1),
                                  ),
                                  child: TextField(
                                    controller: _chatController,
                                    style: const TextStyle(
                                        color: Colors.black87, fontSize: 13),
                                    decoration: InputDecoration(
                                      hintText: _activeZones.isNotEmpty
                                          ? "Ask about ${_activeZones.first['name']}..."
                                          : toName.trim().isNotEmpty
                                              ? "Ask about your route to ${toName.split(',').first}..."
                                              : "Ask traffic rules...",
                                      hintStyle: const TextStyle(
                                          color: Colors.black38, fontSize: 12),
                                      border: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  _askAi();
                                  FocusScope.of(context).unfocus();
                                },
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                      color: Color(0xFF1A73E8),
                                      shape: BoxShape.circle),
                                  child: const Center(
                                      child: Icon(Icons.send,
                                          color: Colors.white, size: 18)),
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                ),
            ],

            // 5. ONBOARDING CONFIGURATION SCREEN (Accessible if Calculator is toggled off and route isn't set)
            if (!_showCalculator && showOnboarding)
              Container(
                color: Colors.white,
                width: double.infinity,
                height: double.infinity,
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),
                      Container(
                        width: 80,
                        height: 80,
                        decoration: const BoxDecoration(
                            color: Color(0xFF1A73E8), shape: BoxShape.circle),
                        child: const Center(
                            child: Icon(Icons.directions_car_filled_rounded,
                                color: Colors.white, size: 40)),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "DriveLegal Assistant",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            decoration: TextDecoration.none),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "AI powered, localized traffic assistant for South and Southeast Asia. Navigate safely with real-time fine calculation, geofencing warnings, and voice alerts.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.black45,
                            decoration: TextDecoration.none),
                      ),
                      const SizedBox(height: 24),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "SELECT VEHICLE TYPE",
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A73E8),
                              letterSpacing: 1.2,
                              decoration: TextDecoration.none),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _buildVehiclePill("Car", "🚗")),
                          const SizedBox(width: 8),
                          Expanded(child: _buildVehiclePill("Bike", "🏍️")),
                          const SizedBox(width: 8),
                          Expanded(child: _buildVehiclePill("Truck", "🚛")),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "PREFERRED LANGUAGE FOR LAW EXPLANATIONS",
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A73E8),
                              letterSpacing: 1.2,
                              decoration: TextDecoration.none),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildLanguageChip("English", "en"),
                          _buildLanguageChip("Nepali (नेपाली)", "np"),
                          _buildLanguageChip("Bengali (বাংলা)", "bn"),
                          _buildLanguageChip("Sinhala (සිංහල)", "si"),
                          _buildLanguageChip("Thai (ไทย)", "th"),
                          _buildLanguageChip("Burmese (မြန်မာ)", "my"),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "VOICE ALERTS CONFIGURATION",
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A73E8),
                              letterSpacing: 1.2,
                              decoration: TextDecoration.none),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildMuteChip("Mute All", _muteAll, () {
                            setState(() => _muteAll = !_muteAll);
                          }),
                          _buildMuteChip("Mute Challan", _muteChallan, () {
                            setState(() => _muteChallan = !_muteChallan);
                          }),
                          _buildMuteChip("Mute Zone", _muteZone, () {
                            setState(() => _muteZone = !_muteZone);
                          }),
                          _buildMuteChip("Mute Navigation", _muteNavigation,
                              () {
                            setState(() => _muteNavigation = !_muteNavigation);
                          }),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _showCalculator = true;
                                  });
                                },
                                icon: const Icon(Icons.calculate,
                                    color: Colors.white, size: 20),
                                label: const Text(
                                  "CALCULATOR",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.0,
                                      decoration: TextDecoration.none),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2E7D32),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: () {
                                  setState(() {
                                    toName = " ";
                                  });
                                  Future.delayed(
                                      const Duration(milliseconds: 100), () {
                                    if (mounted) {
                                      _toFocusNode.requestFocus();
                                    }
                                  });
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1A73E8),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text(
                                  "NAVIGATOR",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.0,
                                      decoration: TextDecoration.none),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            // 6. GLOBAL APP LOADING SCREEN OVERLAY
            if (!_showCalculator && _isInitializing)
              Container(
                color: Colors.white,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Color(0xFF1A73E8)),
                      SizedBox(height: 16),
                      Text(
                        "Initializing DriveLegal...",
                        style: TextStyle(
                            color: Colors.black87,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.none),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVehiclePill(String name, String emoji) {
    final isSelected = selectedVehicleType.toLowerCase() == name.toLowerCase();
    return GestureDetector(
      onTap: () {
        if (mounted) {
          setState(() {
            selectedVehicleType = name;
          });
        }
        if (routeCalculated) _calculateRoute();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color:
                isSelected ? const Color(0xFF1A73E8) : const Color(0xFFE0E0E0),
            width: isSelected ? 2.0 : 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji,
                style: const TextStyle(
                    fontSize: 28, decoration: TextDecoration.none)),
            const SizedBox(height: 6),
            Text(
              name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? const Color(0xFF1A73E8) : Colors.black54,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionsDropdown() {
    if (_suggestions.isEmpty) return const SizedBox.shrink();
    return Positioned(
      top: 175,
      left: 15,
      right: 15,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 220),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1F000000), blurRadius: 10, offset: Offset(0, 4))
          ],
        ),
        child: ListView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: _suggestions.length,
          itemBuilder: (context, index) {
            final item = _suggestions[index];
            final bool isLocal = item["is_local"] == true;
            return ListTile(
              leading: Icon(
                isLocal
                    ? Icons.offline_pin_rounded
                    : Icons.location_on_outlined,
                color:
                    isLocal ? const Color(0xFF4CAF50) : const Color(0xFF1A73E8),
                size: 20,
              ),
              title: Text(
                item["display_name"] ?? "",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 13,
                    decoration: TextDecoration.none),
              ),
              onTap: () => _selectSuggestion(item),
            );
          },
        ),
      ),
    );
  }
}
