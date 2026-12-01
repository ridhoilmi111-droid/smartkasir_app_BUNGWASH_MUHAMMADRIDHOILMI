import 'produk.dart';

class CartItem {
  final Produk produk;
  int kuantiti;

  CartItem({required this.produk, this.kuantiti = 1});

  // Subtotal per item = harga jual x jumlah
  double get subtotal => produk.hargaJual * kuantiti;

  // Tambah kuantiti, maksimal sebanyak sisa stok
  bool tambahKuantiti() {
    if (kuantiti < produk.stok) {
      kuantiti++;
      return true;
    }
    return false;
  }

  // Kurangi kuantiti (minimal 1)
  bool kurangiKuantiti() {
    if (kuantiti > 1) {
      kuantiti--;
      return true;
    }
    return false;
  }
}
