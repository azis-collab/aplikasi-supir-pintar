import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'osrm_service.dart';

class LocationService {
  static StreamSubscription<Position>? _positionStreamSubscription;
  static Timer? _fallbackTimer;
  static final StreamController<Position> _locationStreamController =
      StreamController<Position>.broadcast();
  static Position? _lastKnownPosition;

  // Path Tracing & Connection tracking
  static final List<Position> _pathHistory = [];
  static final List<LatLng> _roadSnappedPath = [];
  static double _totalDistanceMeters = 0.0;
  static DateTime? _lastUpdateTimestamp;

  static bool get isTracking => _positionStreamSubscription != null;
  static Stream<Position> get stream => _locationStreamController.stream;
  static Position? get lastKnownPosition => _lastKnownPosition;
  static List<Position> get pathHistory => List.unmodifiable(_pathHistory);
  static List<LatLng> get roadSnappedPath => List.unmodifiable(_roadSnappedPath);
  static double get totalDistanceMeters => _totalDistanceMeters;
  static DateTime? get lastUpdateTimestamp => _lastUpdateTimestamp;

  /// Starts GPS tracking with fast polling and robust error fallback
  static Future<bool> startTracking({
    int intervalSeconds = 3,
    int distanceFilter = 0,
  }) async {
    if (isTracking) return true;

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint("LocationService: GPS Service disabled on device.");
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        debugPrint("LocationService: Permission denied.");
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      debugPrint("LocationService: Permission denied forever.");
      return false;
    }

    // Immediately fetch initial position so UI has data right away
    try {
      Position initialPos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 3));
      _onNewPosition(initialPos);
    } catch (e) {
      debugPrint("Initial position fetch fallback: $e");
    }

    bool started = false;

    // Try starting with Android Foreground Service notification
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final androidSettings = AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilter,
          forceLocationManager: false,
          intervalDuration: Duration(seconds: intervalSeconds),
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: "GPS Tracking Real-Time",
            notificationText: "Merekam posisi & lintasan bus secara kontinyu.",
            notificationIcon: AndroidResource(name: 'ic_launcher', defType: 'mipmap'),
            enableWakeLock: false,
          ),
        );

        _positionStreamSubscription = Geolocator.getPositionStream(
          locationSettings: androidSettings,
        ).listen(_onNewPosition, onError: (e) {
          debugPrint("Foreground stream error: $e");
        });
        started = true;
      } catch (e) {
        debugPrint("Foreground service failed, attempting standard location settings: $e");
      }
    }

    // Fallback location settings if foreground service failed or on non-Android platforms
    if (!started) {
      try {
        final LocationSettings fallbackSettings = LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: distanceFilter,
        );

        _positionStreamSubscription = Geolocator.getPositionStream(
          locationSettings: fallbackSettings,
        ).listen(_onNewPosition, onError: (e) {
          debugPrint("Standard location stream error: $e");
        });
        started = true;
      } catch (e) {
        debugPrint("Standard location stream failed: $e");
        return false;
      }
    }

    // Timer fallback: polling getCurrentPosition every N seconds if stream is quiet
    _fallbackTimer?.cancel();
    _fallbackTimer = Timer.periodic(Duration(seconds: intervalSeconds), (_) async {
      if (!isTracking) return;
      final now = DateTime.now();
      if (_lastUpdateTimestamp == null ||
          now.difference(_lastUpdateTimestamp!).inSeconds >= intervalSeconds) {
        try {
          Position pos = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
          ).timeout(const Duration(seconds: 2));
          _onNewPosition(pos);
        } catch (e) {
          // Ignore periodic timeout errors
        }
      }
    });

    return true;
  }

  static void _onNewPosition(Position position) async {
    final LatLng newPoint = LatLng(position.latitude, position.longitude);

    if (_lastKnownPosition != null) {
      final dist = Geolocator.distanceBetween(
        _lastKnownPosition!.latitude,
        _lastKnownPosition!.longitude,
        position.latitude,
        position.longitude,
      );
      if (position.accuracy <= 100 && dist < 1000) {
        _totalDistanceMeters += dist;
      }
    }

    _lastKnownPosition = position;
    _lastUpdateTimestamp = DateTime.now();
    _pathHistory.add(position);

    if (_pathHistory.length > 300) {
      _pathHistory.removeAt(0);
    }

    // OSRM Map-Matching: snap path strictly to road network
    if (_roadSnappedPath.isEmpty) {
      _roadSnappedPath.add(newPoint);
    } else {
      final LatLng lastRoadPoint = _roadSnappedPath.last;
      // Fetch exact road route geometry connecting last point to new location
      final roadSegment = await OsrmService.getRoadPath(lastRoadPoint, newPoint);
      if (roadSegment.length > 1) {
        _roadSnappedPath.addAll(roadSegment.sublist(1));
      } else {
        _roadSnappedPath.add(newPoint);
      }

      if (_roadSnappedPath.length > 1000) {
        _roadSnappedPath.removeRange(0, _roadSnappedPath.length - 1000);
      }
    }

    _locationStreamController.add(position);
  }

  static void stopTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
  }

  static void clearPath() {
    _pathHistory.clear();
    _roadSnappedPath.clear();
    _totalDistanceMeters = 0.0;
  }

  static Future<Position> getCurrentLocation() async {
    try {
      if (_lastKnownPosition != null) {
        return _lastKnownPosition!;
      }

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return _defaultPosition();
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return _defaultPosition();
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return _defaultPosition();
      }

      Position? lastPosition = await Geolocator.getLastKnownPosition();
      if (lastPosition != null) {
        _lastKnownPosition = lastPosition;
        return lastPosition;
      }

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 3), onTimeout: () {
        return _defaultPosition();
      });
    } catch (e) {
      return _defaultPosition();
    }
  }

  static Position _defaultPosition() {
    return Position(
      latitude: -6.175392,
      longitude: 106.827153,
      timestamp: DateTime.now(),
      accuracy: 0.0,
      altitude: 0.0,
      altitudeAccuracy: 0.0,
      heading: 0.0,
      headingAccuracy: 0.0,
      speed: 0.0,
      speedAccuracy: 0.0,
    );
  }
}
