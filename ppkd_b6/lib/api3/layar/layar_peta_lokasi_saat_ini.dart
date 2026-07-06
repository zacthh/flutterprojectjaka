import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../layanan/layanan_api.dart';
import '../tema/tema_aplikasi.dart';

class CurrentLocationMapScreen extends StatefulWidget {
  const CurrentLocationMapScreen({
    super.key,
    this.isCheckInMode = false,
    this.isCheckIn,
    required this.lang,
  });

  final bool isCheckInMode;
  final bool? isCheckIn;
  final String lang;

  @override
  State<CurrentLocationMapScreen> createState() =>
      _CurrentLocationMapScreenState();
}

class _CurrentLocationMapScreenState extends State<CurrentLocationMapScreen> {
  StreamSubscription<Position>? _positionStreamSubscription;
  Position? _currentPosition;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _error;

  // ─── Konfigurasi Radius Absensi ────────────────────────────────────────────
  /// Set ke null untuk menonaktifkan validasi radius.
  /// Ganti dengan koordinat kantor/lokasi training yang sesungguhnya.
  static const double? _officeLatitude = null; // contoh: -6.200000
  static const double? _officeLongitude = null; // contoh: 106.816666
  static const double _maxRadiusMeters = 500.0; // radius maksimum absensi
  // ────────────────────────────────────────────────────────────────────────────

  static const String _darkMapStyle =
      '[{"elementType":"geometry","stylers":[{"color":"#242f3e"}]},{"elementType":"labels.text.fill","stylers":[{"color":"#746855"}]},{"elementType":"labels.text.stroke","stylers":[{"color":"#242f3e"}]},{"featureType":"administrative.locality","elementType":"labels.text.fill","stylers":[{"color":"#d59563"}]},{"featureType":"poi","elementType":"labels.text.fill","stylers":[{"color":"#d59563"}]},{"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#263c3f"}]},{"featureType":"poi.park","elementType":"labels.text.fill","stylers":[{"color":"#6b9a76"}]},{"featureType":"road","elementType":"geometry","stylers":[{"color":"#38414e"}]},{"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#212a37"}]},{"featureType":"road","elementType":"labels.text.fill","stylers":[{"color":"#9ca5b3"}]},{"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#746855"}]},{"featureType":"road.highway","elementType":"geometry.stroke","stylers":[{"color":"#1f2835"}]},{"featureType":"road.highway","elementType":"labels.text.fill","stylers":[{"color":"#f3d19c"}]},{"featureType":"transit","elementType":"geometry","stylers":[{"color":"#2f3948"}]},{"featureType":"transit.station","elementType":"labels.text.fill","stylers":[{"color":"#d59563"}]},{"featureType":"water","elementType":"geometry","stylers":[{"color":"#17263c"}]},{"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#515c6d"}]},{"featureType":"water","elementType":"labels.text.stroke","stylers":[{"color":"#17263c"}]}]';

  @override
  void initState() {
    super.initState();
    _startListeningLocation();
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startListeningLocation() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) {
          final shouldOpen = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text('Lokasi Tidak Aktif'),
              content: Text(
                'Layanan lokasi di HP Anda belum diaktifkan.\n\nBuka Pengaturan Lokasi untuk mengaktifkannya.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Batal'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Buka Pengaturan'),
                ),
              ],
            ),
          );
          if (shouldOpen == true) {
            await Geolocator.openLocationSettings();
          }
        }
        if (mounted) {
          setState(() {
            _error =
                'Layanan lokasi belum aktif. Aktifkan GPS di pengaturan HP.';
            _isLoading = false;
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw 'Izin lokasi ditolak. Silakan izinkan akses lokasi.';
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          final shouldOpen = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text('Izin Lokasi Diperlukan'),
              content: Text(
                'Izin lokasi telah ditolak secara permanen.\n\nBuka Pengaturan Aplikasi untuk mengaktifkan izin lokasi secara manual.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('Batal'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Buka Pengaturan'),
                ),
              ],
            ),
          );
          if (shouldOpen == true) {
            await Geolocator.openAppSettings();
          }
        }
        if (mounted) {
          setState(() {
            _error =
                'Izin lokasi ditolak permanen. Aktifkan lewat pengaturan aplikasi.';
            _isLoading = false;
          });
        }
        return;
      }

      // Ambil lokasi awal sekali
      final initialPosition = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.high),
      );

      if (mounted) {
        setState(() {
          _currentPosition = initialPosition;
          _isLoading = false;
        });
      }

      // Dengerin stream lokasi secara real-time
      _positionStreamSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5, // update tiap pindah 5 meter (lebih efisien)
            ),
          ).listen(
            (position) {
              if (mounted) {
                setState(() {
                  _currentPosition = position;
                });
              }
            },
            onError: (err) {
              if (mounted) {
                setState(() => _error = err.toString());
              }
            },
          );
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _refresh() {
    _positionStreamSubscription?.cancel();
    _startListeningLocation();
  }

  Future<void> _submitAttendance() async {
    if (_currentPosition == null) return;

    // Validasi radius jika koordinat kantor dikonfigurasi
    if (_officeLatitude != null && _officeLongitude != null) {
      final distance = Geolocator.distanceBetween(
        _officeLatitude!,
        _officeLongitude!,
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );

      if (distance > _maxRadiusMeters) {
        final distanceStr = distance >= 1000
            ? '${(distance / 1000).toStringAsFixed(1)} km'
            : '${distance.toStringAsFixed(0)} m';

        if (!mounted) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange),
                SizedBox(width: 8),
                Text('Di Luar Area Absensi'),
              ],
            ),
            content: Text(
              'Anda berada %d dari lokasi kantor (batas %r m). Yakin ingin melanjutkan absensi?'
                  .replaceAll('%d', distanceStr)
                  .replaceAll('%r', _maxRadiusMeters.toStringAsFixed(0)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Batal'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Colors.orange),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('Tetap Lanjutkan'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      final apiService = ApiService();
      if (widget.isCheckIn == true) {
        await apiService.checkIn(
          latitude: _currentPosition!.latitude,
          longitude: _currentPosition!.longitude,
        );
      } else {
        await apiService.checkOut(
          latitude: _currentPosition!.latitude,
          longitude: _currentPosition!.longitude,
        );
      }
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${widget.isCheckIn == true ? 'Masuk' : 'Pulang'} ${'Selesai'.toLowerCase()}!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true); // return true buat refresh dashboard
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleText = widget.isCheckInMode
        ? (widget.isCheckIn == true
              ? 'Lokasi Absen Masuk'
              : 'Lokasi Absen Pulang')
        : 'Lokasi Saat Ini';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          titleText,
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black87),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : Colors.black87,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [
                          AppTheme.primaryDark.withValues(alpha: 0.8),
                          Colors.transparent,
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.9),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                ),
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh lokasi',
            onPressed: _refresh,
            icon: Icon(Icons.my_location),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Colors.white))
          : _error != null
          ? GlassBackground(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_off,
                        size: 48,
                        color: Colors.redAccent,
                      ),
                      SizedBox(height: 12),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white),
                      ),
                      SizedBox(height: 16),
                      GlassPrimaryButton(
                        onPressed: _refresh,
                        label: 'Coba Lagi',
                      ),
                    ],
                  ),
                ),
              ),
            )
          : Stack(
              children: [
                Positioned.fill(
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: LatLng(
                        _currentPosition!.latitude,
                        _currentPosition!.longitude,
                      ),
                      zoom: 17,
                    ),
                    style: isDark ? _darkMapStyle : null,

                    markers: {
                      Marker(
                        markerId: MarkerId('current-location'),
                        position: LatLng(
                          _currentPosition!.latitude,
                          _currentPosition!.longitude,
                        ),
                        infoWindow: InfoWindow(title: titleText),
                      ),
                    },
                    myLocationEnabled: true,
                    myLocationButtonEnabled: true,
                    zoomControlsEnabled: false,
                  ),
                ),
                // Glass card koordinat & akurasi
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.black.withValues(alpha: 0.6)
                              : Colors.white.withValues(alpha: 0.85),
                          border: Border(
                            top: BorderSide(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : Colors.black.withValues(alpha: 0.1),
                            ),
                          ),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          20,
                          24,
                          20,
                          24 + MediaQuery.of(context).padding.bottom,
                        ),
                        child: _buildBottomCardContent(context, isDark),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildBottomCardContent(BuildContext context, bool isDark) {
    if (_currentPosition == null) return const SizedBox();

    final accuracy = _currentPosition!.accuracy;
    final isAccurate = accuracy <= 15.0;

    if (widget.isCheckInMode) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: (isAccurate ? Colors.green : Colors.orange).withValues(
                    alpha: 0.15,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isAccurate ? Icons.gps_fixed : Icons.gps_not_fixed,
                  color: isAccurate ? Colors.green : Colors.orange,
                  size: 18,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_currentPosition!.latitude.toStringAsFixed(6)}, ${_currentPosition!.longitude.toStringAsFixed(6)}',
                      style: TextStyle(
                        color: isDark ? Colors.white : Color(0xFF0F172A),
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '${'Akurasi GPS'}: ±${accuracy.toStringAsFixed(1)}m',
                      style: TextStyle(
                        color: isAccurate
                            ? (isDark ? Colors.greenAccent : Colors.green)
                            : (isDark ? Colors.orangeAccent : Colors.orange),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          if (!isAccurate)
            Text(
              'Sinyal GPS kurang akurat. Cari area terbuka di luar ruangan agar akurasi mencapai 15 meter atau lebih baik.',
              style: TextStyle(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.7)
                    : Color(0xFF475569),
                fontSize: 11,
              ),
            ),
          SizedBox(height: 16),
          _isSubmitting
              ? Center(
                  child: CircularProgressIndicator(
                    color: isDark ? Colors.white : Color(0xFF6366F1),
                  ),
                )
              : GlassPrimaryButton(
                  label: isAccurate
                      ? (widget.isCheckIn == true
                            ? 'Kirim Absen Masuk'
                            : 'Kirim Absen Pulang')
                      : 'Menunggu Sinyal GPS (≤ 15m)...',
                  onPressed: isAccurate ? () => _submitAttendance() : null,
                ),
        ],
      );
    } else {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Color(0xFF6366F1).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.my_location,
                  color: isDark ? Colors.white : Color(0xFF6366F1),
                  size: 16,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_currentPosition!.latitude.toStringAsFixed(6)}, ${_currentPosition!.longitude.toStringAsFixed(6)}',
                      style: TextStyle(
                        color: isDark ? Colors.white : Color(0xFF0F172A),
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '${'Akurasi GPS'}: ±${accuracy.toStringAsFixed(1)}m',
                      style: TextStyle(
                        color: isDark ? Colors.white70 : Color(0xFF475569),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          GlassPrimaryButton(
            label: 'Buka di Google Maps',
            onPressed: () => _openExternalMap(_currentPosition!),
          ),
        ],
      );
    }
  }

  Future<void> _openExternalMap(Position position) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
