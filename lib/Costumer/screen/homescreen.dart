import 'dart:convert';
import 'package:billy/notifikasi/notifikasiscreen.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../chekcout/cartsservice.dart';
import '../chekcout/checkoutscreen.dart';
import '../produk/produkmodel.dart';
import '../produk/produkservice.dart';



// ─── Weather Model ───────────────────────────────────────────────────────────

class WeatherData {
  final double temperature;
  final int weatherCode;
  final double windSpeed;
  final int humidity;

  WeatherData({
    required this.temperature,
    required this.weatherCode,
    required this.windSpeed,
    required this.humidity,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    return WeatherData(
      temperature: (current['temperature_2m'] as num).toDouble(),
      weatherCode: current['weather_code'] as int,
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
      humidity: current['relative_humidity_2m'] as int,
    );
  }

  String get description {
    if (weatherCode == 0) return 'Cerah';
    if (weatherCode <= 3) return 'Berawan';
    if (weatherCode <= 48) return 'Berkabut';
    if (weatherCode <= 67) return 'Hujan';
    if (weatherCode <= 77) return 'Bersalju';
    if (weatherCode <= 82) return 'Hujan Lebat';
    if (weatherCode <= 99) return 'Badai Petir';
    return 'Tidak Diketahui';
  }

  IconData get icon {
    if (weatherCode == 0) return Icons.wb_sunny_rounded;
    if (weatherCode <= 3) return Icons.cloud_rounded;
    if (weatherCode <= 48) return Icons.foggy;
    if (weatherCode <= 67) return Icons.grain_rounded;
    if (weatherCode <= 77) return Icons.ac_unit_rounded;
    if (weatherCode <= 82) return Icons.thunderstorm_rounded;
    if (weatherCode <= 99) return Icons.flash_on_rounded;
    return Icons.help_outline_rounded;
  }
}

// ─── Weather Service ──────────────────────────────────────────────────────────

class WeatherService {
  /// Open-Meteo: gratis, tanpa API key, akurasi tinggi.
  /// Ganti latitude/longitude sesuai kota kamu.
  static Future<WeatherData> fetchWeather({
    double latitude = -6.2088,   // Jakarta
    double longitude = 106.8456,
  }) async {
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=$latitude'
      '&longitude=$longitude'
      '&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m'
      '&wind_speed_unit=kmh'
      '&timezone=Asia%2FJakarta',
    );

    final response = await http.get(uri);
    if (response.statusCode == 200) {
      return WeatherData.fromJson(jsonDecode(response.body));
    }
    throw Exception('Gagal memuat data cuaca (${response.statusCode})');
  }
}

// ─── Home Screen ─────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  final CartService cartService;

  const HomeScreen({required this.cartService, super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ProductService _productService = ProductService();

  WeatherData? _weather;
  bool _loadingWeather = true;
  String? _weatherError;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  Future<void> _loadWeather() async {
    setState(() {
      _loadingWeather = true;
      _weatherError = null;
    });
    try {
      final data = await WeatherService.fetchWeather();
      if (mounted) setState(() => _weather = data);
    } catch (e) {
      if (mounted) setState(() => _weatherError = 'Cuaca tidak tersedia');
    } finally {
      if (mounted) setState(() => _loadingWeather = false);
    }
  }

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${p.name} ditambahkan ke keranjang ☕'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: const Text('CoffeeMarket'),
        elevation: 0,
        actions: [
         IconButton(
  icon: const Icon(Icons.notifications_outlined),
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationScreen(),
      ),
    );
  },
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
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Weather Widget ───────────────────────────────────────────────
            _WeatherWidget(
              weather: _weather,
              isLoading: _loadingWeather,
              error: _weatherError,
              onRetry: _loadWeather,
            ),

            // ── Banner Section ───────────────────────────────────────────────
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              height: 180,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6F4E37), Color(0xFF8B6F47)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -30,
                    bottom: -30,
                    child: Opacity(
                      opacity: 0.1,
                      child: const Icon(
                        Icons.local_cafe_rounded,
                        size: 200,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Promosi Spesial',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFFC4A57B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Diskon 30% untuk Kopi Premium',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF6F4E37),
                          ),
                          onPressed: () {},
                          child: const Text(
                            'Belanja Sekarang',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Search Bar ───────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Cari kopi favorit...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: const Icon(Icons.tune),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFDDDDDD)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFDDDDDD)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Categories Section ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Kategori',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6F4E37),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {},
                    child: const Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6F4E37),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _CategoryChip(label: 'Semua', isSelected: true),
                  _CategoryChip(label: 'Arabika'),
                  _CategoryChip(label: 'Robusta'),
                  _CategoryChip(label: 'Blend'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Featured Products Section (real-time dari Firestore) ─────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Produk Unggulan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF6F4E37),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {},
                    child: const Text(
                      'Lihat Semua',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6F4E37),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StreamBuilder<List<Product>>(
              stream: _productService.watchAll(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF6F4E37),
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Gagal memuat produk: ${snapshot.error}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  );
                }

                final allProducts = snapshot.data ?? [];

                if (allProducts.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        'Belum ada produk',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ),
                  );
                }

                // Produk unggulan: rating tertinggi, maksimal 4
                final featured = List<Product>.from(allProducts)
                  ..sort((a, b) => b.rating.compareTo(a.rating));
                final shown = featured.take(4).toList();

                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.75,
                  children: shown
                      .map((product) => _ProductCard(
                            product: product,
                            onAddToCart: () => _addToCart(product),
                          ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Weather Widget ───────────────────────────────────────────────────────────

class _WeatherWidget extends StatelessWidget {
  final WeatherData? weather;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  const _WeatherWidget({
    required this.weather,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFE8DC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6C9B2), width: 0.8),
      ),
      child: isLoading
          ? _buildLoading()
          : error != null
              ? _buildError()
              : _buildWeather(),
    );
  }

  Widget _buildLoading() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF6F4E37),
          ),
        ),
        SizedBox(width: 10),
        Text(
          'Memuat cuaca...',
          style: TextStyle(fontSize: 13, color: Color(0xFF8B6F47)),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Row(
      children: [
        const Icon(Icons.cloud_off_rounded, color: Color(0xFF8B6F47), size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            error!,
            style: const TextStyle(fontSize: 13, color: Color(0xFF8B6F47)),
          ),
        ),
        GestureDetector(
          onTap: onRetry,
          child: const Icon(Icons.refresh_rounded, color: Color(0xFF6F4E37), size: 20),
        ),
      ],
    );
  }

  Widget _buildWeather() {
    final w = weather!;
    return Row(
      children: [
        // Ikon & suhu
        Icon(w.icon, color: const Color(0xFF6F4E37), size: 32),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${w.temperature.toStringAsFixed(1)}°C',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A2E1A),
              ),
            ),
            Text(
              w.description,
              style: const TextStyle(fontSize: 12, color: Color(0xFF8B6F47)),
            ),
          ],
        ),
        const Spacer(),
        // Detail
        _WeatherDetail(
          icon: Icons.water_drop_outlined,
          label: '${w.humidity}%',
          hint: 'Kelembapan',
        ),
        const SizedBox(width: 16),
        _WeatherDetail(
          icon: Icons.air_rounded,
          label: '${w.windSpeed.toStringAsFixed(0)} km/h',
          hint: 'Angin',
        ),
        const SizedBox(width: 12),
        // Tombol refresh kecil
        GestureDetector(
          onTap: onRetry,
          child: const Icon(Icons.refresh_rounded, size: 18, color: Color(0xFF8B6F47)),
        ),
      ],
    );
  }
}

class _WeatherDetail extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;

  const _WeatherDetail({
    required this.icon,
    required this.label,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF6F4E37)),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Color(0xFF4A2E1A),
          ),
        ),
        Text(
          hint,
          style: const TextStyle(fontSize: 9, color: Color(0xFF8B6F47)),
        ),
      ],
    );
  }
}

// ─── Category Chip ────────────────────────────────────────────────────────────

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;

  const _CategoryChip({required this.label, this.isSelected = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF6F4E37) : Colors.white,
        border: Border.all(
          color: const Color(0xFF6F4E37),
          width: isSelected ? 0 : 1,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : const Color(0xFF6F4E37),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// ─── Product Card (kini terhubung ke data Firestore) ─────────────────────────

class _ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onAddToCart;

  const _ProductCard({
    required this.product,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final formattedPrice =
        NumberFormat.decimalPattern('id_ID').format(product.price);

    return Container(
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
          Container(
            height: 100,
            decoration: const BoxDecoration(
              color: Color(0xFFE8DCC8),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Center(
              child: Text(
                product.image.isNotEmpty ? product.image : '☕',
                style: const TextStyle(fontSize: 50),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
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
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Rp $formattedPrice',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF6F4E37),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                        const SizedBox(width: 2),
                        Text(
                          product.rating.toString(),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF999999),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      backgroundColor: const Color(0xFF6F4E37),
                    ),
                    onPressed: onAddToCart,
                    child: const Text('Tambah', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}