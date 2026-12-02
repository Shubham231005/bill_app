import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/template.dart';
import '../models/bill.dart';
import '../models/party.dart';
import '../services/database.dart';
import '../services/formula_engine.dart';
import '../services/pdf_generator.dart';
import 'bill_preview_screen.dart';

class CreateBillScreen extends StatefulWidget {
  final BillTemplate template;
  final Bill? existingBill;

  const CreateBillScreen({super.key, required this.template, this.existingBill});

  @override
  State<CreateBillScreen> createState() => _CreateBillScreenState();
}

class _CreateBillScreenState extends State<CreateBillScreen> {
  final _formKey = GlobalKey<FormState>();
  late Map<String, TextEditingController> _metaControllers;
  late Map<String, TextEditingController> _partyControllers;
  late List<Map<String, TextEditingController>> _itemControllers;
  late List<Map<String, dynamic>> _computedValues;
  List<Party> _parties = [];
  double _grandTotal = 0;
  bool _isLoading = false;
  int _billNumber = 1;
  late final _cgstController = TextEditingController(
      text: _pctText(widget.existingBill?.cgstPercent));
  late final _sgstController = TextEditingController(
      text: _pctText(widget.existingBill?.sgstPercent));
  late final _igstController = TextEditingController(
      text: _pctText(widget.existingBill?.igstPercent));
  late bool _gstOn = widget.template.footer.showTaxSummary ||
      [_cgstController, _sgstController, _igstController]
          .any((c) => (double.tryParse(c.text) ?? 0) > 0);

  static String _pctText(double? v) =>
      v == null || v == 0 ? '0' : (v == v.truncateToDouble() ? '${v.toInt()}' : '$v');

  List<TemplateColumn> get _inputColumns =>
      widget.template.columns.where((c) => !c.isFormula && c.id != 'sr').toList();

  List<TemplateColumn> get _allColumns =>
      widget.template.columns.where((c) => c.id != 'sr').toList();

  @override
  void initState() {
    super.initState();
    _metaControllers = {
      for (final f in widget.template.metaFields)
        f.id: TextEditingController(
          text: widget.existingBill != null
              ? (widget.existingBill!.metaValues[f.id] ?? '')
              : (f.type == 'date'
                  ? DateFormat('dd/MM/yyyy').format(DateTime.now())
                  : ''),
        ),
    };
    _partyControllers = {
      for (final f in widget.template.partyFields)
        f.id: TextEditingController(
            text: widget.existingBill?.partyValues[f.id] ?? ''),
    };

    if (widget.existingBill != null) {
      _billNumber = widget.existingBill!.billNumber;
      _itemControllers = widget.existingBill!.items.map((item) {
        return {
          for (final col in _inputColumns)
            col.id: TextEditingController(
                text: item.values[col.id]?.toString() ?? ''),
        };
      }).toList();
    } else {
      _itemControllers = [_createEmptyItemRow()];
    }

    _computedValues =
        List.generate(_itemControllers.length, (_) => <String, dynamic>{});
    _recomputeAll();
    _loadParties();
    _loadBillNumber();
  }

  Map<String, TextEditingController> _createEmptyItemRow() => {
        for (final col in _inputColumns) col.id: TextEditingController(),
      };

  Future<void> _loadParties() async {
    _parties = await DatabaseService.getParties();
    if (mounted) setState(() {});
  }

  Future<void> _loadBillNumber() async {
    if (widget.existingBill != null) return;
    _billNumber =
        await DatabaseService.getNextBillNumber(widget.template.id);
    if (_metaControllers.containsKey('challan_no')) {
      _metaControllers['challan_no']!.text = _billNumber.toString();
    }
    if (mounted) setState(() {});
  }

  void _recomputeAll() {
    double total = 0;
    for (int i = 0; i < _itemControllers.length; i++) {
      final inputVals = <String, dynamic>{};
      for (final col in _inputColumns) {
        final text = _itemControllers[i][col.id]?.text ?? '';
        if (col.type == 'number') {
          inputVals[col.id] = double.tryParse(text) ?? 0;
        } else {
          inputVals[col.id] = text;  // text and multiline both stored as string
        }
      }
      _computedValues[i] =
          FormulaEngine.computeRow(widget.template.columns, inputVals);
      final rowTotal = _computedValues[i]['total'] ?? _computedValues[i]['amount'] ?? 0;
      if (rowTotal is num) total += rowTotal;
    }
    _grandTotal = total;
  }

  @override
  void dispose() {
    for (final c in _metaControllers.values) c.dispose();
    for (final c in _partyControllers.values) c.dispose();
    for (final row in _itemControllers) {
      for (final c in row.values) c.dispose();
    }
    _cgstController.dispose();
    _sgstController.dispose();
    _igstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingBill != null ? 'Bill Edit Karo' : 'Naya Bill',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSectionHeader('Bill Details'),
            ..._buildMetaFields(),
            const SizedBox(height: 16),
            _buildSectionHeader('Party Details'),
            _buildPartySelector(),
            ..._buildPartyFields(),
            const SizedBox(height: 16),
            _buildSectionHeader('Items'),
            ..._buildItemRows(),
            _buildAddItemButton(),
            const Divider(height: 32, thickness: 2),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('GST lagana hai?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              value: _gstOn,
              onChanged: (v) => setState(() {
                _gstOn = v;
                if (!v) {
                  for (final c in [_cgstController, _sgstController, _igstController]) {
                    c.text = '0';
                  }
                }
              }),
            ),
            if (_gstOn) ...[
              _buildGstFields(),
              const SizedBox(height: 12),
            ],
            _buildGrandTotal(),
            const SizedBox(height: 24),
            _buildSaveButton(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title,
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary)),
      );

  List<Widget> _buildMetaFields() {
    return widget.template.metaFields
        .map((f) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextFormField(
                controller: _metaControllers[f.id],
                decoration: InputDecoration(
                  labelText: f.label,
                  labelStyle: const TextStyle(fontSize: 16),
                  suffixIcon: f.type == 'date'
                      ? const Icon(Icons.calendar_month, size: 28)
                      : null,
                ),
                style: const TextStyle(fontSize: 18),
                keyboardType:
                    f.type == 'auto_number' ? TextInputType.number : null,
                readOnly: f.type == 'date',
                onTap: f.type == 'date'
                    ? () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate:
                              _parseDate(_metaControllers[f.id]!.text) ??
                                  DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (date != null) {
                          _metaControllers[f.id]!.text =
                              DateFormat('dd/MM/yyyy').format(date);
                        }
                      }
                    : null,
              ),
            ))
        .toList();
  }

  Widget _buildPartySelector() {
    if (_parties.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Autocomplete<Party>(
        optionsBuilder: (textEditingValue) {
          if (textEditingValue.text.isEmpty) return _parties;
          return _parties.where((p) =>
              p.name.toLowerCase().contains(textEditingValue.text.toLowerCase()));
        },
        displayStringForOption: (p) => p.name,
        fieldViewBuilder: (ctx, controller, focusNode, onSubmitted) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            decoration: const InputDecoration(
              labelText: 'Party Chuno / Search',
              prefixIcon: Icon(Icons.search, size: 28),
              labelStyle: TextStyle(fontSize: 16),
            ),
            style: const TextStyle(fontSize: 18),
          );
        },
        onSelected: (party) {
          _partyControllers['name']?.text = party.name;
          _partyControllers['address']?.text = party.address ?? '';
          _partyControllers['gstin']?.text = party.gstin ?? '';
          _partyControllers['phone']?.text = party.phone ?? '';
          _partyControllers['state']?.text = party.stateCode ?? '';
          _partyControllers['state_code']?.text = party.stateCode ?? '';
          _partyControllers['place_of_supply']?.text =
              party.placeOfSupply ?? '';
          _partyControllers['pan']?.text = party.pan ?? '';
          setState(() {});
        },
      ),
    );
  }

  List<Widget> _buildPartyFields() {
    return widget.template.partyFields
        .map((f) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextFormField(
                controller: _partyControllers[f.id],
                decoration: InputDecoration(
                  labelText: f.label,
                  labelStyle: const TextStyle(fontSize: 16),
                ),
                style: const TextStyle(fontSize: 16),
              ),
            ))
        .toList();
  }

  List<Widget> _buildItemRows() {
    final widgets = <Widget>[];
    for (int i = 0; i < _itemControllers.length; i++) {
      widgets.add(_buildItemCard(i));
    }
    return widgets;
  }

  Widget _buildItemCard(int index) {
    final sizeColumns =
        _inputColumns.where((c) => c.group == 'sizes').toList();
    final otherColumns =
        _inputColumns.where((c) => c.group != 'sizes').toList();
    final formulaColumns =
        _allColumns.where((c) => c.isFormula).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  child: Text('${index + 1}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                const Spacer(),
                if (_itemControllers.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        for (final c in _itemControllers[index].values) {
                          c.dispose();
                        }
                        _itemControllers.removeAt(index);
                        _computedValues.removeAt(index);
                        _recomputeAll();
                      });
                    },
                  ),
              ],
            ),
            for (final col in otherColumns) ...[
              const SizedBox(height: 8),
              if (col.type == 'multiline')
                TextFormField(
                  controller: _itemControllers[index][col.id],
                  decoration: InputDecoration(
                    labelText: col.label,
                    hintText: 'Jaise: #3192 (blue)\n#3193 (red)',
                    isDense: true,
                    alignLabelWithHint: true,
                  ),
                  maxLines: 4,
                  minLines: 2,
                  keyboardType: TextInputType.multiline,
                  style: const TextStyle(fontSize: 18),
                  onChanged: (_) => setState(() => _recomputeAll()),
                )
              else
                TextFormField(
                  controller: _itemControllers[index][col.id],
                  decoration: InputDecoration(
                    labelText: col.label,
                    isDense: true,
                  ),
                  keyboardType:
                      col.type == 'number' ? TextInputType.number : null,
                  style: const TextStyle(fontSize: 18),
                  onChanged: (_) => setState(() => _recomputeAll()),
                ),
            ],
            if (sizeColumns.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Sizes:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: sizeColumns
                    .map((col) => SizedBox(
                          width: 70,
                          child: TextFormField(
                            controller: _itemControllers[index][col.id],
                            decoration: InputDecoration(
                              labelText: col.label,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 10),
                            ),
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 18),
                            onChanged: (_) => setState(() => _recomputeAll()),
                          ),
                        ))
                    .toList(),
              ),
            ],
            if (formulaColumns.isNotEmpty) ...[
              const Divider(height: 20),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: formulaColumns.map((col) {
                  final val = _computedValues.length > index
                      ? _computedValues[index][col.id]
                      : 0;
                  final display = val is num ? _formatNum(val.toDouble()) : '0';
                  return Chip(
                    label: Text('${col.label}: $display',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAddItemButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: () {
          setState(() {
            _itemControllers.add(_createEmptyItemRow());
            _computedValues.add({});
          });
        },
        icon: const Icon(Icons.add, size: 28),
        label: const Text('+ Aur Item Daalo',
            style: TextStyle(fontSize: 18)),
      ),
    );
  }

  Widget _buildGstFields() {
    final cgst = double.tryParse(_cgstController.text) ?? 0;
    final sgst = double.tryParse(_sgstController.text) ?? 0;
    final igst = double.tryParse(_igstController.text) ?? 0;
    final taxAmount = _grandTotal * (cgst + sgst + igst) / 100;
    final totalWithTax = _grandTotal + taxAmount;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _cgstController,
                decoration: const InputDecoration(labelText: 'CGST %', isDense: true),
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 18),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _sgstController,
                decoration: const InputDecoration(labelText: 'SGST %', isDense: true),
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 18),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _igstController,
                decoration: const InputDecoration(labelText: 'IGST %', isDense: true),
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 18),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        if (taxAmount > 0) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Tax:', style: TextStyle(fontSize: 16)),
              Text('₹ ${_formatNum(taxAmount)}',
                  style: const TextStyle(fontSize: 16, color: Colors.orange)),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total with Tax:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Text('₹ ${_formatNum(totalWithTax)}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildGrandTotal() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('TOTAL:',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          Text('₹ ${_formatNum(_grandTotal)}',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        onPressed: _isLoading ? null : _saveBill,
        icon: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 3))
            : const Icon(Icons.check_circle, size: 32),
        label: Text(_isLoading ? 'Ruko...' : 'Bill Banao ✔',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }

  Future<void> _saveBill() async {
    setState(() => _isLoading = true);

    try {
      final items = <BillItem>[];
      for (int i = 0; i < _itemControllers.length; i++) {
        final vals = Map<String, dynamic>.from(_computedValues[i]);
        for (final col in _inputColumns) {
          if (col.type == 'text' || col.type == 'multiline') {
            vals[col.id] = _itemControllers[i][col.id]?.text ?? '';
          }
        }
        items.add(BillItem(values: vals));
      }

      final metaValues = <String, String>{};
      for (final f in widget.template.metaFields) {
        final text = _metaControllers[f.id]?.text.trim() ?? '';
        if (f.type == 'auto_number') {
          _billNumber = int.tryParse(text) ?? _billNumber;
          metaValues[f.id] = _billNumber.toString();
        } else {
          metaValues[f.id] = text;
        }
      }

      final partyValues = <String, String>{};
      for (final f in widget.template.partyFields) {
        partyValues[f.id] = _partyControllers[f.id]?.text ?? '';
      }

      final bill = Bill(
        id: widget.existingBill?.id ?? const Uuid().v4(),
        templateId: widget.template.id,
        billNumber: _billNumber,
        date: _parseDate(_metaControllers['date']?.text) ?? DateTime.now(),
        metaValues: metaValues,
        partyName: partyValues['name'] ?? '',
        partyValues: partyValues,
        items: items,
        totalAmount: _grandTotal,
        cgstPercent: double.tryParse(_cgstController.text) ?? 0,
        sgstPercent: double.tryParse(_sgstController.text) ?? 0,
        igstPercent: double.tryParse(_igstController.text) ?? 0,
        isDelivered: widget.existingBill?.isDelivered ?? false,
        isPaid: widget.existingBill?.isPaid ?? false,
        createdAt: widget.existingBill?.createdAt,
      );
      bill.updatedAt = DateTime.now();

      final pdfFile =
          await PdfGenerator.generateBillPdf(widget.template, bill);
      bill.pdfPath = pdfFile.path;
      final oldPath = widget.existingBill?.pdfPath;
      if (oldPath != null && oldPath != pdfFile.path && File(oldPath).existsSync()) {
        File(oldPath).deleteSync();
      }

      await DatabaseService.saveBill(bill);

      final partyName = partyValues['name'] ?? '';
      if (partyName.isNotEmpty) {
        final existingParties = await DatabaseService.getParties();
        final alreadyExists =
            existingParties.any((p) => p.name.toLowerCase() == partyName.toLowerCase());
        if (!alreadyExists) {
          await DatabaseService.saveParty(Party(
            id: const Uuid().v4(),
            name: partyName,
            address: partyValues['address'],
            gstin: partyValues['gstin'],
            phone: partyValues['phone'],
            stateCode: partyValues['state_code'],
            placeOfSupply: partyValues['place_of_supply'],
          ));
        }
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              BillPreviewScreen(bill: bill, template: widget.template),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  DateTime? _parseDate(String? text) {
    if (text == null || text.isEmpty) return null;
    try {
      return DateFormat('dd/MM/yyyy').parse(text);
    } catch (_) {
      return null;
    }
  }

  String _formatNum(double n) {
    if (n == n.truncate()) {
      return NumberFormat('#,##,###', 'en_IN').format(n.truncate());
    }
    return NumberFormat('#,##,###.##', 'en_IN').format(n);
  }
}
