import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/bill.dart';
import '../models/template.dart';
import '../services/database.dart';
import 'bill_preview_screen.dart';
import 'create_bill_screen.dart';

class BillListScreen extends StatefulWidget {
  const BillListScreen({super.key});

  @override
  State<BillListScreen> createState() => _BillListScreenState();
}

class _BillListScreenState extends State<BillListScreen> {
  List<Bill> _bills = [];
  Map<String, BillTemplate> _templates = {};
  String _filter = 'all'; // all, pending, done
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final bills = await DatabaseService.getBills();
    final templates = await DatabaseService.getTemplates();
    _templates = {for (final t in templates) t.id: t};
    setState(() {
      _bills = bills;
      _isLoading = false;
    });
  }

  List<Bill> get _filteredBills {
    var result = _bills;
    if (_filter == 'pending') {
      result = result.where((b) => !b.isDelivered || !b.isPaid).toList();
    } else if (_filter == 'done') {
      result = result.where((b) => b.isDelivered && b.isPaid).toList();
    }
    if (_searchQuery.isNotEmpty) {
      result = result
          .where((b) =>
              b.partyName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              b.billNumber.toString().contains(_searchQuery))
          .toList();
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Purane Bill',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Party ya bill number se search karo...',
                prefixIcon: Icon(Icons.search, size: 28),
              ),
              style: const TextStyle(fontSize: 16),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                _filterChip('Sab', 'all'),
                const SizedBox(width: 8),
                _filterChip('Pending', 'pending'),
                const SizedBox(width: 8),
                _filterChip('Done ✔', 'done'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredBills.isEmpty
                    ? const Center(
                        child: Text('Koi bill nahi mila',
                            style: TextStyle(fontSize: 18, color: Colors.grey)))
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: _filteredBills.length,
                          itemBuilder: (ctx, i) =>
                              _buildBillCard(_filteredBills[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final selected = _filter == value;
    return FilterChip(
      label: Text(label, style: const TextStyle(fontSize: 15)),
      selected: selected,
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Widget _buildBillCard(Bill bill) {
    final template = _templates[bill.templateId];
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (template != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    BillPreviewScreen(bill: bill, template: template),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('#${bill.billNumber}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  if (bill.isDelivered)
                    const Icon(Icons.local_shipping, color: Colors.green, size: 20),
                  if (bill.isPaid)
                    const Icon(Icons.payments, color: Colors.green, size: 20),
                  const Spacer(),
                  Text(DateFormat('dd MMM yyyy').format(bill.date),
                      style: const TextStyle(color: Colors.grey)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                bill.partyName.isNotEmpty ? bill.partyName : 'No party',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text('₹ ${NumberFormat('#,##,###.##', 'en_IN').format(bill.totalAmount)}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  _statusButton(bill),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusButton(Bill bill) {
    return PopupMenuButton<String>(
      icon: Icon(
        bill.isDelivered && bill.isPaid
            ? Icons.check_circle
            : Icons.pending_actions,
        color: bill.isDelivered && bill.isPaid ? Colors.green : Colors.orange,
        size: 28,
      ),
      onSelected: (val) async {
        if (val == 'delivered') {
          await DatabaseService.toggleDelivered(bill.id, !bill.isDelivered);
        } else if (val == 'paid') {
          await DatabaseService.togglePaid(bill.id, !bill.isPaid);
        } else if (val == 'edit') {
          final template = _templates[bill.templateId];
          if (template != null) {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    CreateBillScreen(template: template, existingBill: bill),
              ),
            );
          }
        } else if (val == 'delete') {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Delete?'),
              content: const Text('Kya aap yeh bill delete karna chahte ho?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Nahi')),
                TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Haan, delete karo',
                        style: TextStyle(color: Colors.red))),
              ],
            ),
          );
          if (confirm == true) {
            await DatabaseService.deleteBill(bill.id);
          }
        }
        _loadData();
      },
      itemBuilder: (ctx) => [
        PopupMenuItem(
          value: 'delivered',
          child: Row(children: [
            Icon(bill.isDelivered ? Icons.close : Icons.local_shipping,
                size: 22),
            const SizedBox(width: 8),
            Text(bill.isDelivered ? 'Delivery undo' : 'Deliver ho gaya ✔'),
          ]),
        ),
        PopupMenuItem(
          value: 'paid',
          child: Row(children: [
            Icon(bill.isPaid ? Icons.close : Icons.payments, size: 22),
            const SizedBox(width: 8),
            Text(bill.isPaid ? 'Payment undo' : 'Payment mil gaya ✔'),
          ]),
        ),
        const PopupMenuItem(
          value: 'edit',
          child: Row(children: [
            Icon(Icons.edit, size: 22),
            SizedBox(width: 8),
            Text('Edit karo'),
          ]),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(children: [
            Icon(Icons.delete, color: Colors.red, size: 22),
            SizedBox(width: 8),
            Text('Delete', style: TextStyle(color: Colors.red)),
          ]),
        ),
      ],
    );
  }
}
