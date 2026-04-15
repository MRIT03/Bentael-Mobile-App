import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mbtiles/mbtiles.dart';
import 'package:path_provider/path_provider.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_map_tiles_mbtiles/vector_map_tiles_mbtiles.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  MbTilesVectorTileProvider? _tileProvider;
  MbTiles? _mbtiles;
  Style? _style;
  bool _isLoading = true;
  String? _error;

  // Center from metadata bounds: (34.136, 35.689, 34.143, 35.714)
  static const LatLng _initialCenter = LatLng(34.1395, 35.7015);
  static const double _initialZoom = 12;

  @override
  void initState() {
    super.initState();
    _loadMbtiles();
  }

  Future<void> _loadMbtiles() async {
    try {
      final mbtilesPath = await _copyMbtilesFromAssetsIfNeeded(
        assetPath: 'assets/maps/map2.mbtiles',
        fileName: 'map2.mbtiles',
      );

      final mbtiles = MbTiles(mbtilesPath: mbtilesPath);

      final provider = MbTilesVectorTileProvider(
        mbtiles: mbtiles,
        silenceTileNotFound: true,
      );

      // Load an OpenMapTiles-compatible style
      final style = await StyleReader(
        uri: 'https://tiles.stadiamaps.com/styles/osm_bright.json',
      ).read();

      // Debug: print what source names this style expects
      debugPrint('Style sources: ${style.providers.tileProviderBySource.keys}');

      setState(() {
        _mbtiles = mbtiles;
        _tileProvider = provider;
        _style = style;
        _isLoading = false;
      });
    } catch (e, stack) {
      debugPrint('MBTiles error: $e\n$stack');
      setState(() {
        _error = 'Failed to load map: $e';
        _isLoading = false;
      });
    }
  }

  Future<String> _copyMbtilesFromAssetsIfNeeded({
    required String assetPath,
    required String fileName,
  }) async {
    final appDir = await getApplicationDocumentsDirectory();
    final file = File('${appDir.path}/$fileName');
    if (!await file.exists()) {
      final byteData = await rootBundle.load(assetPath);
      await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
    }
    return file.path;
  }

  @override
  void dispose() {
    _mbtiles?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Map')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_error!, textAlign: TextAlign.center),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trail Map'),
        centerTitle: true,
      ),
      body: FlutterMap(
        options: const MapOptions(
          initialCenter: _initialCenter,
          initialZoom: _initialZoom,
          minZoom: 0,
          maxZoom: 25,
        ),
        children: [
          VectorTileLayer(
            theme: _style!.theme,
            sprites: _style!.sprites,
            tileProviders: TileProviders({
              // We'll update this key once we see what the style expects
              'openmaptiles': _tileProvider!,
            }),
          ),
        ],
      ),
    );
  }
}