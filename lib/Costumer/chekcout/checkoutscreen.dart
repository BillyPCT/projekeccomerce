import 'dart:typed_data';
// import 'dart:io';
// import 'package:path_provider/path_provider.dart';
// import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../notifikasi/notifikasiservice.dart';
import 'cartsservice.dart';
import 'checkoutmodel.dart';


class CheckoutScreen extends StatefulWidget {
  final CartService cartService;

  const CheckoutScreen({required this.cartService, super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _showHistory = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: const Text('Keranjang Belanja'),
        backgroundColor: const Color(0xFF6F4E37),
        foregroundColor: Colors.white,
      ),
      body: ListenableBuilder(
        listenable: widget.cartService,
        builder: (context, _) {
          return _showHistory ? _buildHistory() : _buildCart();
        },
      ),
    );
  }

  Widget _buildTabBar(int historyCount) {
    return Container(
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _showHistory = false),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: !_showHistory
                          ? const Color(0xFF6F4E37)
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  'Keranjang (${widget.cartService.totalItems})',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: !_showHistory
                        ? const Color(0xFF6F4E37)
                        : const Color(0xFF999999),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _showHistory = true),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: _showHistory
                          ? const Color(0xFF6F4E37)
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  'Riwayat ($historyCount)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _showHistory
                        ? const Color(0xFF6F4E37)
                        : const Color(0xFF999999),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCart() {
    final items = widget.cartService.items;

    return Column(
      children: [
        // Tab Navigation (jumlah riwayat sementara 0 di tab Keranjang,
        // akan diperbarui otomatis lewat StreamBuilder saat tab Riwayat dibuka)
        StreamBuilder<List<CheckoutModel>>(
          stream: widget.cartService.watchHistory(),
          builder: (context, snapshot) {
            return _buildTabBar(snapshot.data?.length ?? 0);
          },
        ),
        const Divider(height: 0),

        // Cart Items
        if (items.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 64,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Keranjang kosong',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tambahkan produk kopi favorit Anda',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) => _buildCartItem(items[index]),
            ),
          ),

        // Summary & Checkout Button
        if (items.isNotEmpty)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6F4E37),
                      ),
                    ),
                    Text(
                      'Rp ${widget.cartService.totalPrice}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6F4E37),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF6F4E37)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          widget.cartService.clearCart();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Keranjang dikosongkan'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        child: const Text(
                          'Kosongkan',
                          style: TextStyle(color: Color(0xFF6F4E37)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6F4E37),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: widget.cartService.isCheckingOut
                            ? null
                            : () => _showCheckoutDialog(),
                        child: widget.cartService.isCheckingOut
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Checkout',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCartItem(CartItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFFE8DCC8),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(item.image, style: const TextStyle(fontSize: 40)),
            ),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.category,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF999999),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Rp ${item.price}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Color(0xFF6F4E37),
                  ),
                ),
              ],
            ),
          ),

          // Quantity & Delete
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => widget.cartService.removeItem(item.id),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.close,
                    size: 18,
                    color: Colors.red,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFDDDDDD)),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (item.quantity > 1) {
                          widget.cartService.updateQuantity(
                            item.id,
                            item.quantity - 1,
                          );
                        }
                      },
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        child: const Text(
                          '−',
                          style: TextStyle(
                            fontSize: 16,
                            color: Color(0xFF6F4E37),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 32,
                      alignment: Alignment.center,
                      child: Text(
                        '${item.quantity}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        widget.cartService.updateQuantity(
                          item.id,
                          item.quantity + 1,
                        );
                      },
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        child: const Text(
                          '+',
                          style: TextStyle(
                            fontSize: 16,
                            color: Color(0xFF6F4E37),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistory() {
    return StreamBuilder<List<CheckoutModel>>(
      stream: widget.cartService.watchHistory(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF6F4E37)),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Gagal memuat riwayat: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          );
        }

        final history = snapshot.data ?? [];

        if (history.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.history_rounded,
                  size: 64,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 16),
                Text(
                  'Riwayat checkout kosong',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: history.length,
          itemBuilder: (context, index) => _buildHistoryItem(history[index]),
        );
      },
    );
  }

  Widget _buildHistoryItem(CheckoutModel checkout) {
    final formatter = DateFormat('dd MMM yyyy, HH:mm');
    final shortId = checkout.id.length >= 6
        ? checkout.id.substring(0, 6)
        : checkout.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFEEEEEE)),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#$shortId',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Color(0xFF6F4E37),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatter.format(checkout.timestamp),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF999999),
                      ),
                    ),
                  ],
                ),
               Row(
  children: [
    Text(
      'Rp ${checkout.totalPrice}',
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 14,
        color: Color(0xFF6F4E37),
      ),
    ),

    const SizedBox(width: 8),

    // Download
    // GestureDetector(
    //   onTap: () => _downloadReceipt(checkout),
    //   child: Container(
    //     padding: const EdgeInsets.all(6),
    //     decoration: BoxDecoration(
    //       color: Colors.green,
    //       borderRadius: BorderRadius.circular(6),
    //     ),
    //     child: const Icon(
    //       Icons.download,
    //       size: 16,
    //       color: Colors.white,
    //     ),
    //   ),
    // ),

    const SizedBox(width: 6),

    // Print
    GestureDetector(
      onTap: () => _printReceipt(checkout),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFF6F4E37),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Icon(
          Icons.print_outlined,
          size: 16,
          color: Colors.white,
        ),
      ),
    ),
  ],
),
              ],
            ),
          ),

          // Items
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...checkout.items.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF333333),
                                  ),
                                ),
                                Text(
                                  '${item.quantity}x',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF999999),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'Rp ${item.subtotal}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF6F4E37),
                            ),
                          ),
                        ],
                      ),
                    )),
                const Divider(height: 12, thickness: 0.5),
                Text(
                  '${checkout.totalItems} item',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF999999),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCheckoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Checkout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total belanja: Rp ${widget.cartService.totalPrice}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Total item: ${widget.cartService.totalItems}',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 16),
            const Text(
              'Lanjutkan ke pembayaran?',
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6F4E37),
            ),
            onPressed: () async {
              Navigator.pop(context);

              // Ambil snapshot keranjang SEBELUM checkout() mengosongkannya,
              // supaya data pesanan untuk admin & notifikasi tetap akurat.
              final cartSnapshot = List<CartItem>.from(widget.cartService.items);
              final totalPriceSnapshot = widget.cartService.totalPrice;
              final totalItemsSnapshot = widget.cartService.totalItems;

              try {
                await widget.cartService.checkout();

                // Kirim data pesanan ke admin (koleksi 'orders') + buat
                // notifikasi "pesanan diterima" untuk pembeli.
                await _createOrderForAdmin(
                  cartSnapshot,
                  totalPriceSnapshot,
                  totalItemsSnapshot,
                );

                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('Checkout berhasil! Terima kasih atas pembelian Anda'),
                    duration: Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Checkout gagal: $e'),
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            },
            child: const Text(
              'Checkout',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Menulis dokumen pesanan ke koleksi `orders` (dibaca oleh admin di
  /// halaman "Manajemen Pesanan") dan membuat notifikasi untuk pembeli.
  /// Dipisah dari CartService supaya tidak perlu mengubah file itu.
  Future<void> _createOrderForAdmin(
    List<CartItem> items,
    int totalPrice,
    int totalItems,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final orderRef = await FirebaseFirestore.instance.collection('orders').add({
      'buyerId': user.uid,
      'buyerName': user.displayName?.isNotEmpty == true
          ? user.displayName
          : (user.email ?? 'Pelanggan'),
      'buyerEmail': user.email,
      'items': items
          .map((item) => {
                'name': item.name,
                'qty': item.quantity,
                'price': item.price,
                'subtotal': item.price * item.quantity,
              })
          .toList(),
      'totalItems': totalItems,
      'totalPrice': totalPrice,
      'status': 'menunggu',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await NotificationService.createOrderCreatedNotification(
      buyerId: user.uid,
      orderId: orderRef.id,
      totalPrice: totalPrice,
    );
  }

//unduh pdf 
// Future<void> _downloadReceipt(CheckoutModel checkout) async {
//   try {
//     final pdfBytes = await _buildReceiptPdf(checkout);

//     final directory = await getApplicationDocumentsDirectory();

//     final file = File(
//       '${directory.path}/nota_${checkout.id}.pdf',
//     );

//     await file.writeAsBytes(pdfBytes);

//     if (!mounted) return;

//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text('PDF berhasil disimpan di:\n${file.path}'),
//       ),
//     );
//   } catch (e) {
//     debugPrint(e.toString());
//   }
// }
  // ─── Cetak Nota PDF ──────────────────────────────────────
  Future<void> _printReceipt(CheckoutModel checkout) async {
    await Printing.layoutPdf(
      name: 'nota_${checkout.id}.pdf',
      onLayout: (format) => _buildReceiptPdf(checkout),
    );
  }

  Future<Uint8List> _buildReceiptPdf(CheckoutModel checkout) async {
    final formatter = DateFormat('dd MMM yyyy, HH:mm');
    final shortId = checkout.id.length >= 6
        ? checkout.id.substring(0, 6)
        : checkout.id;
    final doc = pw.Document();
    final brown = PdfColor.fromInt(0xFF6F4E37);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'NOTA PEMBELIAN KOPI',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: brown,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text('No. Transaksi: #$shortId',
                  style: const pw.TextStyle(fontSize: 10)),
              pw.Text(formatter.format(checkout.timestamp),
                  style: const pw.TextStyle(fontSize: 10)),
              pw.SizedBox(height: 12),
              pw.Divider(color: brown),
              pw.SizedBox(height: 4),
              pw.Row(
                children: [
                  pw.Expanded(
                    flex: 4,
                    child: pw.Text('Item',
                        style:
                            pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.Expanded(
                    flex: 1,
                    child: pw.Text('Qty',
                        style:
                            pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text('Subtotal',
                        textAlign: pw.TextAlign.right,
                        style:
                            pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Divider(thickness: 0.5),
              ...checkout.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 4),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 4,
                        child: pw.Text(item.name,
                            style: const pw.TextStyle(fontSize: 11)),
                      ),
                      pw.Expanded(
                        flex: 1,
                        child: pw.Text('${item.quantity}x',
                            style: const pw.TextStyle(fontSize: 11)),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text('Rp ${item.subtotal}',
                            textAlign: pw.TextAlign.right,
                            style: const pw.TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Divider(color: brown),
              pw.SizedBox(height: 6),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Total Item', style: const pw.TextStyle(fontSize: 11)),
                  pw.Text('${checkout.totalItems}',
                      style: const pw.TextStyle(fontSize: 11)),
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Total Bayar',
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                          color: brown)),
                  pw.Text('Rp ${checkout.totalPrice}',
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                          color: brown)),
                ],
              ),
              pw.SizedBox(height: 28),
              pw.Center(
                child: pw.Text(
                  'Terima kasih telah berbelanja kopi bersama kami :)',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }
}