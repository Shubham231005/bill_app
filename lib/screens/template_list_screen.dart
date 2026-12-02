import 'package:flutter/material.dart';
import '../models/template.dart';
import '../services/database.dart';

class TemplateListScreen extends StatefulWidget {
  const TemplateListScreen({super.key});

  @override
  State<TemplateListScreen> createState() => _TemplateListScreenState();
}

class _TemplateListScreenState extends State<TemplateListScreen> {
  List<BillTemplate> _templates = [];

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    _templates = await DatabaseService.getTemplates();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bill Designs',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: _templates.isEmpty
          ? const Center(
              child: Text('Koi design nahi hai',
                  style: TextStyle(fontSize: 18, color: Colors.grey)))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _templates.length,
              itemBuilder: (ctx, i) => _buildTemplateCard(_templates[i]),
            ),
    );
  }

  Widget _buildTemplateCard(BillTemplate template) {
    final colNames = template.columns
        .where((c) => c.id != 'sr')
        .map((c) => c.label)
        .join(' | ');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.description, size: 32, color: Colors.indigo),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(template.name,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      Text(template.billType,
                          style: const TextStyle(
                              fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(template.header.businessName,
                style: const TextStyle(fontSize: 15)),
            if (template.header.address != null)
              Text(template.header.address!,
                  style: const TextStyle(fontSize: 13, color: Colors.grey)),
            const Divider(height: 16),
            Text('Columns: $colNames',
                style: const TextStyle(fontSize: 13, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
