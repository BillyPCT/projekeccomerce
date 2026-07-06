import 'package:flutter/material.dart';

import '../chekcout/cartsservice.dart';
import '../chekcout/checkoutscreen.dart';
import '../produk/produkmodel.dart';
import '../produk/produkservice.dart';



class ProductScreen extends StatefulWidget {
  final CartService cartService;
  const ProductScreen({required this.cartService, super.key});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  final _service = ProductService();
  String _selectedCategory = 'Semua';
  String _selectedSort = 'Terbaru';

  // ─── Filter + Sort (dilakukan di sisi client) ───────────
  List<Product> _applyFilterSort(List<Product> all) {
    var list = _selectedCategory == 'Semua'
        ? List<Product>.from(all)
        : all.where((p) => p.category == _selectedCategory).toList();

    switch (_selectedSort) {
      case 'Harga Terendah':
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'Harga Tertinggi':
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'Rating':
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      default:
        // 'Terbaru' – sudah diurutkan dari Firestore (createdAt desc)
        break;
    }
    return list;
  }

  // ─── Dialog Tambah / Edit ────────────────────────────────
  void _showDialog({Product? product}) {
    final nameCtrl =
        TextEditingController(text: product?.name ?? '');
    final priceCtrl =
        TextEditingController(text: product?.price.toString() ?? '');
    final ratingCtrl =
        TextEditingController(text: product?.rating.toString() ?? '');
    final reviewsCtrl =
        TextEditingController(text: product?.reviews.toString() ?? '');
    final categoryNotifier =
        ValueNotifier<String>(product?.category ?? 'Arabika');

    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          product == null ? 'Tambah Produk' : 'Edit Produk',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF6F4E37),
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildField(nameCtrl, 'Nama Produk'),
              const SizedBox(height: 12),

              // Dropdown Kategori
              ValueListenableBuilder<String>(
                valueListenable: categoryNotifier,
                builder: (_, val, _) =>
                    DropdownButtonFormField<String>(
                  initialValue: val,
                  decoration: _inputDecor('Kategori'),
                  items: ['Arabika', 'Robusta', 'Blend']
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) categoryNotifier.value = v;
                  },
                ),
              ),
              const SizedBox(height: 12),

              _buildField(priceCtrl, 'Harga',
                  prefix: 'Rp ', type: TextInputType.number),
              const SizedBox(height: 12),
              _buildField(ratingCtrl, 'Rating (0–5)',
                  type: const TextInputType.numberWithOptions(decimal: true)),
              const SizedBox(height: 12),
              _buildField(reviewsCtrl, 'Jumlah Review',
                  type: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6F4E37),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              // ── Validasi ─────────────────────────────────
              if ([
                nameCtrl.text,
                priceCtrl.text,
                ratingCtrl.text,
                reviewsCtrl.text,
              ].any((t) => t.trim().isEmpty)) {
                _snack('Semua field harus diisi');
                return;
              }

              final price = int.tryParse(priceCtrl.text.trim());
              final rating = double.tryParse(ratingCtrl.text.trim());
              final reviews = int.tryParse(reviewsCtrl.text.trim());

              if (price == null || rating == null || reviews == null) {
                _snack('Harga, rating, dan review harus berupa angka');
                return;
              }
              if (rating < 0 || rating > 5) {
                _snack('Rating harus antara 0 dan 5');
                return;
              }
              if (isSaving) return;
              isSaving = true;

              try {
                if (product == null) {
                  // ── CREATE ──────────────────────────────
                  await _service.create(
                    name: nameCtrl.text.trim(),
                    category: categoryNotifier.value,
                    price: price,
                    rating: rating,
                    reviews: reviews,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _snack('Produk berhasil ditambahkan ✅');
                } else {
                  // ── UPDATE ──────────────────────────────
                  await _service.update(
                    id: product.id,
                    name: nameCtrl.text.trim(),
                    category: categoryNotifier.value,
                    price: price,
                    rating: rating,
                    reviews: reviews,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _snack('Produk berhasil diperbarui ✅');
                }
              } catch (e) {
                isSaving = false;
                _snack('Gagal menyimpan: $e');
              }
            },
            child: Text(product == null ? 'Tambah' : 'Perbarui'),
          ),
        ],
      ),
    );
  }

  // ─── Dialog Hapus ────────────────────────────────────────
  void _confirmDelete(Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Produk'),
        content:
            Text('Yakin ingin menghapus "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await _service.delete(product.id);
                _snack('Produk berhasil dihapus 🗑️');
              } catch (e) {
                _snack('Gagal menghapus: $e');
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  // ─── Tambah ke Keranjang ─────────────────────────────────
  void _addToCart(Product p) {
    widget.cartService.addItem(
      CartItem(
        id: p.id,
        name: p.name,
        category: p.category,
        price: p.price,
        image: p.image,
        quantity: 1,
      ),
    );
    _snack('${p.name} ditambahkan ke keranjang ☕');
  }

  // ─── Helper ──────────────────────────────────────────────
  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  TextField _buildField(
    TextEditingController ctrl,
    String label, {
    String? prefix,
    TextInputType type = TextInputType.text,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      decoration: _inputDecor(label, prefix: prefix),
    );
  }

  InputDecoration _inputDecor(String label, {String? prefix}) =>
      InputDecoration(
        labelText: label,
        prefixText: prefix,
        border: const OutlineInputBorder(),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      );

  // ─── Build ───────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
     appBar: AppBar(
        title: const Text('Product Coffe'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          ListenableBuilder(
            listenable: widget.cartService,
            builder: (context, _) {
              final itemCount = widget.cartService.totalItems;
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart_outlined),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              CheckoutScreen(cartService: widget.cartService),
                        ),
                      );
                    },
                  ),
                  if (itemCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 20,
                          minHeight: 20,
                        ),
                        child: Text(
                          '$itemCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Filter & Sort ─────────────────────────────
          _FilterSortBar(
            selectedCategory: _selectedCategory,
            selectedSort: _selectedSort,
            onCategoryChanged: (c) =>
                setState(() => _selectedCategory = c),
            onSortChanged: (s) => setState(() => _selectedSort = s),
          ),

          // ── Produk (Stream dari Firebase) ─────────────
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: _service.watchAll(),
              builder: (context, snapshot) {
                // Loading
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                            color: Color(0xFF6F4E37)),
                        SizedBox(height: 16),
                        Text('Memuat produk dari Firebase…',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                // Error
                if (snapshot.hasError) {
                  return _ErrorWidget(error: snapshot.error.toString());
                }

                final products =
                    _applyFilterSort(snapshot.data ?? []);

                // Kosong
                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.coffee_outlined,
                            size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text(
                          'Tidak ada produk',
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                // Grid Produk
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: products.length,
                  itemBuilder: (_, i) => _ProductCard(
                    product: products[i],
                    onEdit: () => _showDialog(product: products[i]),
                    onDelete: () => _confirmDelete(products[i]),
                    onAddToCart: () => _addToCart(products[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF6F4E37),
        foregroundColor: Colors.white,
        onPressed: () => _showDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Widget Pendukung
// ─────────────────────────────────────────────────────────────────

class _FilterSortBar extends StatelessWidget {
  final String selectedCategory;
  final String selectedSort;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onSortChanged;

  const _FilterSortBar({
    required this.selectedCategory,
    required this.selectedSort,
    required this.onCategoryChanged,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kategori chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Arabika', 'Robusta', 'Blend']
                  .map(
                    (label) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _CategoryChip(
                        label: label,
                        isSelected: selectedCategory == label,
                        onTap: () => onCategoryChanged(label),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Sort
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Urutkan:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6F4E37),
                ),
              ),
              DropdownButton<String>(
                value: selectedSort,
                underline: const SizedBox(),
                style: const TextStyle(
                  color: Color(0xFF333333),
                  fontSize: 13,
                ),
                items: [
                  'Terbaru',
                  'Harga Terendah',
                  'Harga Tertinggi',
                  'Rating',
                ]
                    .map((v) =>
                        DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) onSortChanged(v);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6F4E37) : Colors.white,
          border: Border.all(color: const Color(0xFF6F4E37)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color:
                isSelected ? Colors.white : const Color(0xFF6F4E37),
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddToCart;

  const _ProductCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Card utama
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gambar
              Container(
                height: 120,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8DCC8),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Text(
                        product.image,
                        style: const TextStyle(fontSize: 60),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade400,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          product.category,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Info
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 14, color: Colors.amber),
                        const SizedBox(width: 2),
                        Text(
                          '${product.rating}',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                        ),
                        Text(
                          ' (${product.reviews})',
                          style: const TextStyle(
                              fontSize: 10, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Rp ${product.price ~/ 1000}K',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF6F4E37),
                          ),
                        ),
                        GestureDetector(
                          onTap: onAddToCart,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: const Color(0xFF6F4E37),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.add,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Tombol Edit & Delete (pojok kiri atas)
        Positioned(
          top: 4,
          left: 4,
          child: Row(
            children: [
              _IconBtn(
                  icon: Icons.edit,
                  color: Colors.blue.shade400,
                  onTap: onEdit),
              const SizedBox(width: 4),
              _IconBtn(
                  icon: Icons.delete,
                  color: Colors.red.shade400,
                  onTap: onDelete),
            ],
          ),
        ),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _IconBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 4,
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 15),
      ),
    );
  }
}

class _ErrorWidget extends StatelessWidget {
  final String error;
  const _ErrorWidget({required this.error});

  @override
  Widget build(BuildContext context) {
    final isPermission = error.contains('permission-denied');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isPermission ? Icons.lock_outline : Icons.wifi_off,
              size: 64,
              color: Colors.red.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              isPermission
                  ? 'Akses Firestore ditolak'
                  : 'Gagal memuat data',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            if (isPermission) ...[
              const Text(
                'Buka Firebase Console → Firestore → Rules\nlalu ubah rules menjadi:',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'allow read, write: if true;',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    color: Color(0xFF6F4E37),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ] else
              Text(
                error,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: Colors.grey, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }
}