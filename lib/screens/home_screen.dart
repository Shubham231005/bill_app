import 'package:flutter/material.dart';
import '../models/template.dart';
import '../services/database.dart';
import '../services/drive_service.dart';
import '../services/template_samples.dart';
import 'create_bill_screen.dart';
import 'bill_list_screen.dart';
import 'party_list_screen.dart';
import 'settings_screen.dart';
import 'template_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    // Built-in designs are refreshed on every launch so app updates reach
    // already-installed phones.
    await DatabaseService.saveTemplate(TemplateSamples.balajiEnterprises());
    await DatabaseService.saveTemplate(TemplateSamples.kaminiTextile());
    await DatabaseService.saveTemplate(TemplateSamples.gujaratFreightTools());
    // Silently restore any previous Google Drive sign-in.
    await DriveService.tryRestoreSignIn();
    setState(() => _initialized = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Balaji Enterprises',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, size: 28),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildButton(
              context,
              icon: Icons.add_circle,
              label: 'Naya Bill Banao',
              subtitle: 'Create new bill',
              color: Colors.green,
              onTap: () => _selectTemplateAndCreate(context),
            ),
            const SizedBox(height: 16),
            _buildButton(
              context,
              icon: Icons.history,
              label: 'Purane Bill',
              subtitle: 'View bill history',
              color: Colors.blue,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const BillListScreen())),
            ),
            const SizedBox(height: 16),
            _buildButton(
              context,
              icon: Icons.people,
              label: 'Party List',
              subtitle: 'Manage parties',
              color: Colors.orange,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PartyListScreen())),
            ),
            const SizedBox(height: 16),
            _buildButton(
              context,
              icon: Icons.design_services,
              label: 'Bill Designs',
              subtitle: 'Manage templates',
              color: Colors.purple,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const TemplateListScreen())),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 80,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withAlpha(25),
          foregroundColor: color,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
          side: BorderSide(color: color.withAlpha(80)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 36),
            const SizedBox(width: 16),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                Text(subtitle,
                    style: TextStyle(fontSize: 14, color: color.withAlpha(180))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectTemplateAndCreate(BuildContext context) async {
    final templates = await DatabaseService.getTemplates();
    if (!mounted) return;

    if (templates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pehle ek bill design banao')));
      return;
    }

    if (templates.length == 1) {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => CreateBillScreen(template: templates.first)));
      return;
    }

    final selected = await showModalBottomSheet<BillTemplate>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bill Design Chuno',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ...templates.map((t) => ListTile(
                  leading: const Icon(Icons.description, size: 32),
                  title: Text(t.name, style: const TextStyle(fontSize: 18)),
                  subtitle: Text(t.billType),
                  onTap: () => Navigator.pop(ctx, t),
                )),
          ],
        ),
      ),
    );

    if (selected != null && mounted) {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => CreateBillScreen(template: selected)));
    }
  }
}
