import 'package:flutter/foundation.dart';

import 'checkoutmodel.dart';
import 'checkoutservice.dart';

class CartItem {
  final String id;
  final String name;
  final String category;
  final int price;
  final String image;
  int quantity;
  final DateTime addedAt;

  CartItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.image,
    this.quantity = 1,
    DateTime? addedAt,
  }) : addedAt = addedAt ?? DateTime.now();

  int get subtotal => price * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(
      id: id,
      name: name,
      category: category,
      price: price,
      image: image,
      quantity: quantity ?? this.quantity,
      addedAt: addedAt,
    );
  }
}

class CartService extends ChangeNotifier {
  final CheckoutService _checkoutService = CheckoutService();

  final List<CartItem> _items = [];
  bool _isCheckingOut = false;

  List<CartItem> get items => _items;

  /// True selagi proses simpan checkout ke Firestore berlangsung.
  bool get isCheckingOut => _isCheckingOut;

  int get itemCount => _items.length;
  int get totalItems => _items.fold(0, (sum, item) => sum + item.quantity);
  int get totalPrice => _items.fold(0, (sum, item) => sum + item.subtotal);

  /// Riwayat checkout kini bersumber langsung dari Firestore (real-time),
  /// bukan lagi disimpan di memori lokal.
  Stream<List<CheckoutModel>> watchHistory() => _checkoutService.watchHistory();

  void addItem(CartItem item) {
    final existingIndex = _items.indexWhere((i) => i.id == item.id);

    if (existingIndex >= 0) {
      _items[existingIndex] = _items[existingIndex].copyWith(
        quantity: _items[existingIndex].quantity + item.quantity,
      );
    } else {
      _items.add(item);
    }
    notifyListeners();
  }

  void removeItem(String itemId) {
    _items.removeWhere((item) => item.id == itemId);
    notifyListeners();
  }

  void updateQuantity(String itemId, int quantity) {
    final index = _items.indexWhere((i) => i.id == itemId);
    if (index >= 0) {
      if (quantity <= 0) {
        _items.removeAt(index);
      } else {
        _items[index] = _items[index].copyWith(quantity: quantity);
      }
      notifyListeners();
    }
  }

  /// Simpan transaksi ke Firestore lalu kosongkan keranjang.
  /// Melempar exception jika gagal, supaya UI bisa menampilkan pesan error
  /// (mis. saat rules Firestore menolak akses).
  Future<void> checkout() async {
    if (_items.isEmpty || _isCheckingOut) return;

    _isCheckingOut = true;
    notifyListeners();

    try {
      final checkoutItems = _items
          .map((item) => CheckoutItemModel(
                name: item.name,
                category: item.category,
                price: item.price,
                quantity: item.quantity,
                subtotal: item.subtotal,
              ))
          .toList();

      await _checkoutService.saveCheckout(
        items: checkoutItems,
        totalPrice: totalPrice,
        totalItems: totalItems,
      );

      _items.clear();
    } finally {
      _isCheckingOut = false;
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}