import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class NativeAdListTile extends StatefulWidget {
  const NativeAdListTile({super.key});

  @override
  State<NativeAdListTile> createState() => _NativeAdListTileState();
}

class _NativeAdListTileState extends State<NativeAdListTile> {
  NativeAd? _nativeAd;
  bool _isLoaded = false;

  static const String _unitId = 'ca-app-pub-6910879012807180/1808905419';

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    print('Loading native ad with unit ID: $_unitId');
    final NativeAd ad = NativeAd(
      adUnitId: _unitId,
      factoryId: 'listTile',
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          print('Native ad loaded successfully');
          setState(() {
            _nativeAd = ad as NativeAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          print('Native ad failed to load: $error');
          ad.dispose();
          setState(() {
            _isLoaded = false;
          });
        },
      ),
    );
    ad.load();
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _nativeAd == null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Container(width: 40, height: 40, color: Colors.grey.shade300),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 12, color: Colors.grey.shade300),
                  const SizedBox(height: 6),
                  Container(height: 10, width: 120, color: Colors.grey.shade200),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(width: 64, height: 32, color: Colors.grey.shade300),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: AdWidget(ad: _nativeAd!),
    );
  }
}


