import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/enums.dart';
import '../../data/models/device.dart';
import '../../providers/discovery_provider.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/discovery/device_tile.dart';
import '../../widgets/discovery/qr_dialog.dart';

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _radarController;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DiscoveryProvider>().startDiscovery();
    });
  }

  @override
  void dispose() {
    _radarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final discovery = context.watch<DiscoveryProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Devices'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code),
            tooltip: 'QR Code Pairing',
            onPressed: () => _showQRDialog(context),
          ),
          IconButton(
            icon: Icon(
              discovery.isDiscovering ? Icons.stop : Icons.search,
            ),
            tooltip: discovery.isDiscovering ? 'Stop' : 'Start Discovery',
            onPressed: () {
              if (discovery.isDiscovering) {
                discovery.stopDiscovery();
              } else {
                discovery.startDiscovery();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Radar animation area
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  theme.colorScheme.primaryContainer,
                  theme.scaffoldBackgroundColor,
                ],
              ),
            ),
            child: Center(
              child: discovery.isDiscovering
                  ? AnimatedBuilder(
                      animation: _radarController,
                      builder: (context, child) {
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Animated radar circles
                            for (int i = 0; i < 3; i++)
                              _RadarCircle(
                                animation: _radarController,
                                delay: i * 0.33,
                              ),
                            // Center icon
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.phone_android,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                            // Device count
                            Positioned(
                              bottom: 16,
                              child: Text(
                                '${discovery.nearbyDevices.length} device(s) found',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.wifi_find,
                          size: 64,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap search to find nearby devices',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          // Nearby devices
          if (discovery.nearbyDevices.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Text(
                    'Nearby',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: discovery.nearbyDevices.length,
                itemBuilder: (context, index) {
                  final device = discovery.nearbyDevices[index];
                  return DeviceTile(
                    device: device,
                    onTap: () => _onDeviceTap(context, device),
                    onTrust: () => discovery.trustDevice(device),
                  );
                },
              ),
            ),
          ] else
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.devices_other,
                      size: 48,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No devices found yet',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Make sure both devices are on the same Wi-Fi network',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

          // Trusted devices section
          if (discovery.trustedDevices.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Text(
                    'Trusted Devices',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: discovery.trustedDevices.length,
                itemBuilder: (context, index) {
                  final device = discovery.trustedDevices[index];
                  return _TrustedDeviceChip(device: device);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showQRDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => const QRDialog(),
    );
  }

  void _onDeviceTap(BuildContext context, Device device) async {
    final navigator = Navigator.of(context);
    final chatProvider = context.read<ChatProvider>();
    final chat = await chatProvider.createPrivateChat(device.id, device.name);
    if (mounted) {
      navigator.pushNamed('/chat', arguments: chat.id);
    }
  }
}

class _RadarCircle extends StatelessWidget {
  final Animation<double> animation;
  final double delay;

  const _RadarCircle({required this.animation, required this.delay});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = ((animation.value + delay) % 1.0);
        return Container(
          width: 40 + (value * 120),
          height: 40 + (value * 120),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 1.0 - value),
              width: 2,
            ),
          ),
        );
      },
    );
  }
}

class _TrustedDeviceChip extends StatelessWidget {
  final Device device;

  const _TrustedDeviceChip({required this.device});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.all(4),
      child: Container(
        width: 80,
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              device.platform == DevicePlatform.ios
                  ? Icons.phone_iphone
                  : Icons.phone_android,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 4),
            Text(
              device.name,
              style: theme.textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            Icon(
              Icons.verified,
              size: 14,
              color: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}
