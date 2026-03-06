import 'package:flutter/material.dart';
import '../../shared/widgets/common_app_bar.dart';

class ManifestTrackingScreen extends StatelessWidget {
  final String manifestId;
  final String manifestNumber;

  const ManifestTrackingScreen({
    super.key,
    required this.manifestId,
    required this.manifestNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CommonAppBar(
        title: 'Track Manifest #$manifestNumber',
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.map, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('Tracking information will be displayed here.'),
          ],
        ),
      ),
    );
  }
}
