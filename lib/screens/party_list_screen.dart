import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/party.dart';
import '../services/database.dart';

class PartyListScreen extends StatefulWidget {
  const PartyListScreen({super.key});

  @override
  State<PartyListScreen> createState() => _PartyListScreenState();
}

class _PartyListScreenState extends State<PartyListScreen> {
  List<Party> _parties = [];

  @override
  void initState() {
    super.initState();
    _loadParties();
  }

  Future<void> _loadParties() async {
    _parties = await DatabaseService.getParties();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Party List',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPartyForm(context),
        icon: const Icon(Icons.add, size: 28),
        label: const Text('Nayi Party', style: TextStyle(fontSize: 16)),
      ),
      body: _parties.isEmpty
          ? const Center(
              child: Text('Koi party nahi hai.\nBill banate waqt apne aap save hogi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey)))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _parties.length,
              itemBuilder: (ctx, i) => _buildPartyCard(_parties[i]),
            ),
    );
  }

  Widget _buildPartyCard(Party party) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          child: Text(party.name.isNotEmpty ? party.name[0].toUpperCase() : '?',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        title: Text(party.name,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (party.address != null && party.address!.isNotEmpty)
              Text(party.address!, style: const TextStyle(fontSize: 14)),
            if (party.gstin != null && party.gstin!.isNotEmpty)
              Text('GSTIN: ${party.gstin!}',
                  style: const TextStyle(fontSize: 13, color: Colors.grey)),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (val) async {
            if (val == 'edit') {
              _showPartyForm(context, party: party);
            } else if (val == 'delete') {
              await DatabaseService.deleteParty(party.id);
              _loadParties();
            }
          },
          itemBuilder: (ctx) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(
                value: 'delete',
                child: Text('Delete', style: TextStyle(color: Colors.red))),
          ],
        ),
      ),
    );
  }

  Future<void> _showPartyForm(BuildContext context, {Party? party}) async {
    final nameC = TextEditingController(text: party?.name ?? '');
    final addressC = TextEditingController(text: party?.address ?? '');
    final gstinC = TextEditingController(text: party?.gstin ?? '');
    final phoneC = TextEditingController(text: party?.phone ?? '');

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(party != null ? 'Party Edit Karo' : 'Nayi Party',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: nameC,
              decoration: const InputDecoration(labelText: 'Party Name *'),
              style: const TextStyle(fontSize: 18),
              autofocus: true,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: addressC,
              decoration: const InputDecoration(labelText: 'Address'),
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: gstinC,
              decoration: const InputDecoration(labelText: 'GSTIN'),
              style: const TextStyle(fontSize: 16),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneC,
              decoration: const InputDecoration(labelText: 'Phone'),
              keyboardType: TextInputType.phone,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  if (nameC.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Save', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      await DatabaseService.saveParty(Party(
        id: party?.id ?? const Uuid().v4(),
        name: nameC.text.trim(),
        address: addressC.text.trim().isEmpty ? null : addressC.text.trim(),
        gstin: gstinC.text.trim().isEmpty ? null : gstinC.text.trim(),
        phone: phoneC.text.trim().isEmpty ? null : phoneC.text.trim(),
      ));
      _loadParties();
    }

    nameC.dispose();
    addressC.dispose();
    gstinC.dispose();
    phoneC.dispose();
  }
}
