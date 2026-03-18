import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GoogleMapController? _mapController;

  LatLng? _currentPosition;
  StreamSubscription<Position>? _positionStream;

  bool isTracking = false;

  // 🔥 STORE PATH POINTS
  final List<LatLng> _polylinePoints = [];

  // 🔐 Request Permission
  Future<void> _requestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception("GPS is OFF");
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception("Permission denied forever");
    }
  }

  // 📍 Get initial location
  Future<void> _getCurrentLocation() async {
    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    LatLng pos = LatLng(position.latitude, position.longitude);

    setState(() {
      _currentPosition = pos;

      // 🔥 ADD FIRST POINT
      _polylinePoints.add(pos);
    });

    _moveCamera(pos);
  }

  // ▶️ START TRACKING
  void _startTracking() {
    if (isTracking) return;

    print("Tracking Started");

    _positionStream?.cancel();

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
      ),
    ).listen((Position position) {
      LatLng newPos = LatLng(position.latitude, position.longitude);

      print("NEW LOCATION: ${position.latitude}, ${position.longitude}");

      setState(() {
        _currentPosition = newPos;

        // 🔥 ADD POINT TO PATH
        _polylinePoints.add(newPos);
      });

      _moveCamera(newPos);
    });

    setState(() {
      isTracking = true;
    });
  }

  // ⏹ STOP TRACKING
  void _stopTracking() {
    _positionStream?.cancel();

    setState(() {
      isTracking = false;
    });

    print("Tracking Stopped");
  }

  // 🎥 Move camera
  void _moveCamera(LatLng pos) {
    _mapController?.animateCamera(
      CameraUpdate.newLatLng(pos),
    );
  }

  // 🚀 INIT
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _requestPermission();
    await _getCurrentLocation();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  // 🖥 UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Live Location Tracker ❤️")),

      body: _currentPosition == null
          ? const Center(child: CircularProgressIndicator())
          : GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _currentPosition!,
                zoom: 19,
              ),
              onMapCreated: (controller) {
                _mapController = controller;
              },

              // ✅ interaction
              zoomControlsEnabled: true,
              zoomGesturesEnabled: true,
              scrollGesturesEnabled: true,
              rotateGesturesEnabled: true,

              // ✅ show location
              myLocationEnabled: true,
              myLocationButtonEnabled: true,

              // ✅ marker
              markers: {
                Marker(
                  markerId: const MarkerId("current"),
                  position: _currentPosition!,
                  infoWindow: const InfoWindow(title: "You are here"),
                ),
              },

              // 🔥 POLYLINE (PATH)
              polylines: {
                Polyline(
                  polylineId: const PolylineId("route"),
                  points: _polylinePoints,
                  color: Colors.blue,
                  width: 5,
                ),
              },
            ),

      // 🔥 BUTTONS
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: isTracking ? null : _startTracking,
            backgroundColor: Colors.green,
            heroTag: "start",
            child: const Icon(Icons.play_arrow),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: isTracking ? _stopTracking : null,
            backgroundColor: Colors.red,
            heroTag: "stop",
            child: const Icon(Icons.stop),
          ),
        ],
      ),
    );
  }
}