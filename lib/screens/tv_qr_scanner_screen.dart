import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../auth/auth_service.dart';
import '../auth/tv_qr_login_payload.dart';
import '../widgets/ygntv_brand.dart';

class TvQrScannerScreen extends StatefulWidget {
  const TvQrScannerScreen({required this.service, super.key});

  final AuthService service;

  @override
  State<TvQrScannerScreen> createState() => _TvQrScannerScreenState();
}

class _TvQrScannerScreenState extends State<TvQrScannerScreen> {
  bool _busy = false;
  bool _invalidNoticeShown = false;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy) return;

    String? rawValue;
    for (final barcode in capture.barcodes) {
      final candidate = barcode.rawValue;
      if (candidate != null && candidate.isNotEmpty) {
        rawValue = candidate;
        break;
      }
    }

    final payload = TvQrLoginPayload.tryParse(rawValue);
    if (payload == null) {
      if (!_invalidNoticeShown && mounted) {
        _invalidNoticeShown = true;
        _message('That QR code is not a YGNTV TV sign-in code.');
      }
      return;
    }

    setState(() => _busy = true);
    try {
      final preview = await widget.service.inspectTvQrLogin(
        requestId: payload.requestId,
        challenge: payload.challenge,
      );
      if (!mounted) return;

      final deviceName = '${preview['device_name'] ?? 'TV device'}';
      final platform = '${preview['platform'] ?? ''}'.replaceAll('_', ' ');
      final appVersion = '${preview['app_version'] ?? ''}';
      final approved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: ygntvPanel,
          title: const Text('Approve TV sign-in?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                deviceName,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Text(
                [platform, if (appVersion.isNotEmpty) 'Version $appVersion']
                    .where((value) => value.isNotEmpty)
                    .join(' · '),
                style: const TextStyle(color: ygntvMuted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              const Text(
                'Approving signs this TV into your YGNTV account. Continue only if this is your TV.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: ygntvRed),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Approve'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      if (approved == true) {
        await widget.service.approveTvQrLogin(
          requestId: payload.requestId,
          challenge: payload.challenge,
        );
        if (!mounted) return;
        _message('TV sign-in approved.');
        Navigator.of(context).pop(true);
      } else {
        setState(() => _busy = false);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _message(error.toString());
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0B0B0E),
    appBar: AppBar(
      title: const Text('Scan TV sign-in code'),
      backgroundColor: ygntvPanel,
      foregroundColor: Colors.white,
      centerTitle: true,
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Sign in to your TV',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 5),
            const Text(
              'Point your camera at the YGNTV QR code shown on your TV. You will confirm the device before it signs in.',
              style: TextStyle(color: ygntvMuted, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(onDetect: _onDetect),
                    IgnorePointer(
                      child: Center(
                        child: Container(
                          width: 250,
                          height: 250,
                          decoration: BoxDecoration(
                            border: Border.all(color: ygntvRed, width: 3),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                    if (_busy)
                      ColoredBox(
                        color: Colors.black.withValues(alpha: .55),
                        child: const Center(
                          child: CircularProgressIndicator(color: ygntvRed),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: ygntvPanel,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: .07)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, color: ygntvGold, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Only approve a TV you recognize. QR sign-in codes expire after 3 minutes.',
                      style: TextStyle(color: ygntvMuted, fontSize: 11, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
