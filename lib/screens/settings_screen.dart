import 'package:flutter/material.dart';
import '../services/drive_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final connected = DriveService.isSignedIn;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Google Drive ─────────────────────────────────────────────
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          connected ? Icons.cloud_done : Icons.cloud_off,
                          color: connected ? Colors.green : Colors.grey,
                          size: 36,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Google Drive Backup',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      connected
                          ? '✓ Connected: ${DriveService.userEmail}'
                          : 'Abhi connected nahi hai.\nConnect karo toh har bill apne aap Google Drive pe save ho jayega.',
                      style: TextStyle(
                          fontSize: 15,
                          color: connected
                              ? Colors.green[700]
                              : Colors.grey[700]),
                    ),
                    if (connected) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Drive folder: Balaji Enterprises Bills / Saal / Mahina / Party',
                        style: TextStyle(
                            fontSize: 13, color: Colors.grey[600],
                            fontStyle: FontStyle.italic),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : (connected ? _disconnect : _connect),
                        icon: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5))
                            : Icon(
                                connected ? Icons.link_off : Icons.add_link,
                                size: 26),
                        label: Text(
                          connected ? 'Disconnect' : 'Connect Google Account',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              connected ? Colors.red[50] : Colors.blue,
                          foregroundColor:
                              connected ? Colors.red[700] : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Info box ─────────────────────────────────────────────────
            if (!connected)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue, size: 22),
                        SizedBox(width: 8),
                        Text('Drive connect karne ke baad:',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.blue)),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      '• Har naya bill automatically Drive pe upload hoga\n'
                      '• Folder: Balaji Enterprises Bills → Saal → Mahina → Party\n'
                      '• Phone kho gaya toh bhi bills safe rahenge\n'
                      '• PC pe bhi dekh sakte hain',
                      style: TextStyle(fontSize: 14, height: 1.5),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _connect() async {
    setState(() => _loading = true);
    final success = await DriveService.signIn();
    if (!mounted) return;
    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        success
            ? 'Google Drive connected! Ab har bill Drive pe save hoga ✓'
            : 'Sign in nahi hua. Dobara try karo.',
      ),
      backgroundColor: success ? Colors.green : Colors.red,
      duration: const Duration(seconds: 3),
    ));
  }

  Future<void> _disconnect() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Drive disconnect karein?'),
        content: const Text(
            'Drive backup band ho jayega. Bills sirf phone pe rahenge.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style:
                  ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Disconnect',
                  style: TextStyle(color: Colors.white))),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _loading = true);
    await DriveService.signOut();
    if (mounted) setState(() => _loading = false);
  }
}
