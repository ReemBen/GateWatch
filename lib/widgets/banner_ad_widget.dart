import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  static const String _adUnitId = 'ca-app-pub-6910879012807180/5786280072';

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    final BannerAd banner = BannerAd(
      adUnitId: _adUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          setState(() {
            _bannerAd = ad as BannerAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          ad.dispose();
          setState(() {
            _isLoaded = false;
          });
        },
      ),
    );
    banner.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double height = _bannerAd?.size.height.toDouble() ?? 50;
    final double width = _bannerAd?.size.width.toDouble() ?? double.infinity;

    return Container(
      width: width,
      height: height,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: _isLoaded && _bannerAd != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AdWidget(ad: _bannerAd!),
            )
          : Center(
              child: Text(
                'Loading ad...',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
              ),
            ),
    );
  }
}


