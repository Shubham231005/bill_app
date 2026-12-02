import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/template.dart';
import '../models/bill.dart';
import '../services/drive_service.dart';
import '../services/pdf_generator.dart';

enum _DriveStatus { idle, uploading, success, failed }

class BillPreviewScreen extends StatefulWidget {
  final Bill bill;
  final BillTemplate template;

  const BillPreviewScreen(
      {super.key, required this.bill, required this.template});

  @override
  State<BillPreviewScreen> createState() => _BillPreviewScreenState();
}

class _BillPreviewScreenState extends State<BillPreviewScreen> {
  _DriveStatus _driveStatus = _DriveStatus.idle;

  @override
  void initState() {
    super.initState();
    _tryUploadToDrive();
  }

  Future<void> _tryUploadToDrive() async {
    if (!DriveService.isSignedIn) return;
    final pdfPath = widget.bill.pdfPath;
    if (pdfPath == null) return;

    setState(() => _driveStatus = _DriveStatus.uploading);

    final made = widget.bill.createdAt;
    final year = DateFormat('yyyy').format(made);
    final month = DateFormat('MM-MMMM').format(made);
    final party =
        (widget.bill.partyName.isNotEmpty ? widget.bill.partyName : 'General')
            .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

    final id = await DriveService.uploadBillPdf(
      File(pdfPath),
      year: year,
      month: month,
      party: party,
    );

    if (mounted) {
      setState(() =>
          _driveStatus = id != null ? _DriveStatus.success : _DriveStatus.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Bill #${widget.bill.billNumber}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.share, size: 28),
            tooltip: 'WhatsApp pe bhejo',
            onPressed: () => _shareBill(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Drive upload status banner ──────────────────────────────
          if (_driveStatus != _DriveStatus.idle) _buildDriveBanner(),

          // ── PDF preview ─────────────────────────────────────────────
          Expanded(
            child: PdfPreview(
              build: (format) async {
                final file = await PdfGenerator.generateBillPdf(
                    widget.template, widget.bill);
                return File(file.path).readAsBytesSync();
              },
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              pdfFileName:
                  'Bill-${widget.bill.billNumber.toString().padLeft(4, '0')}.pdf',
            ),
          ),

          // ── Bottom action buttons ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.popUntil(context, (route) => route.isFirst);
                    },
                    icon: const Icon(Icons.home, size: 28),
                    label: const Text('Home', style: TextStyle(fontSize: 18)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _shareBill(context),
                    icon: const Icon(Icons.send, size: 28),
                    label: const Text('Share', style: TextStyle(fontSize: 18)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriveBanner() {
    final (icon, text, bg, iconColor) = switch (_driveStatus) {
      _DriveStatus.uploading => (
          Icons.cloud_upload,
          'Google Drive pe upload ho raha hai...',
          Colors.blue.shade50,
          Colors.blue,
        ),
      _DriveStatus.success => (
          Icons.cloud_done,
          'Google Drive pe save ho gaya ✓',
          Colors.green.shade50,
          Colors.green,
        ),
      _DriveStatus.failed => (
          Icons.cloud_off,
          'Drive upload nahi hua — check internet',
          Colors.orange.shade50,
          Colors.orange,
        ),
      _ => (Icons.cloud, '', Colors.white, Colors.grey),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _driveStatus == _DriveStatus.uploading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: iconColor))
              : Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 13, color: Colors.grey[800])),
          ),
          if (_driveStatus == _DriveStatus.failed)
            TextButton(
              onPressed: _tryUploadToDrive,
              child: const Text('Retry',
                  style:
                      TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
            ),
        ],
      ),
    );
  }

  Future<void> _shareBill(BuildContext context) async {
    if (widget.bill.pdfPath == null) return;
    await Share.shareXFiles(
      [XFile(widget.bill.pdfPath!)],
      text:
          'Bill #${widget.bill.billNumber} - ${widget.bill.partyName} - ₹${widget.bill.totalAmount}',
    );
  }
}
