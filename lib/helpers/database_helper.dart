import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/produk.dart';
import '../models/karyawan.dart';
import '../models/pelanggan.dart';
import '../models/transaksi.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('smartkasir.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return await openDatabase(
        filePath,
        version: 4,
        onCreate: _createDB,
        onUpgrade: _onUpgradeDB,
      );
    }
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 4,
      onCreate: _createDB,
      onUpgrade: _onUpgradeDB,
    );
  }

  // Database baru: buat 5 tabel + data awal
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_produk TEXT UNIQUE,
        nama_produk TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga_beli REAL NOT NULL,
        harga_jual REAL NOT NULL,
        stok INTEGER NOT NULL,
        gambar_path TEXT,
        diskon_persen INTEGER DEFAULT 0,
        created_at TEXT
      )
    ''');
    for (final produk in produkAwalSQLite) {
      await db.insert('produk', produk.toMap());
    }

    await _buatTabelKaryawan(db);
    await _buatTabelPelanggan(db);
    await _buatTabelTransaksi(db);
  }

  // Database lama: tambahkan tabel yang belum ada
  Future<void> _onUpgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _buatTabelKaryawan(db);
    }
    if (oldVersion < 3) {
      await _buatTabelPelanggan(db);
    }
    if (oldVersion < 4) {
      await _buatTabelTransaksi(db);
    }
  }

  Future<void> _buatTabelKaryawan(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_karyawan TEXT NOT NULL,
        pin TEXT NOT NULL,
        peran TEXT NOT NULL
      )
    ''');
    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Ahmad Kasir', '1234', 'Kasir')
    ''');
    await db.rawInsert('''
      INSERT INTO karyawan (nama_karyawan, pin, peran)
      VALUES ('Siti Supervisor', '8888', 'Manajer')
    ''');
  }

  Future<void> _buatTabelPelanggan(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_pelanggan TEXT UNIQUE NOT NULL,
        nama_pelanggan TEXT NOT NULL,
        nomor_wa TEXT NOT NULL,
        alamat TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.insert('pelanggan', {
      'kode_pelanggan': 'CUST-001',
      'nama_pelanggan': 'Warung Bu Siti',
      'nomor_wa': '081234567890',
      'alamat': 'Jl. Hasan Basri No. 12, Banjarmasin',
      'latitude': -3.298280,
      'longitude': 114.588820,
      'created_at': '2026-11-01 09:00:00',
    });
    await db.insert('pelanggan', {
      'kode_pelanggan': 'CUST-002',
      'nama_pelanggan': 'Budi Santoso',
      'nomor_wa': '085712345678',
      'alamat': 'Jl. Kayu Tangi II No. 45, Banjarmasin',
      'latitude': -3.295410,
      'longitude': 114.582150,
      'created_at': '2026-11-02 10:30:00',
    });
  }

  // Tabel transaksi (induk) + detail_transaksi (rincian), plus 2 contoh transaksi
  Future<void> _buatTabelTransaksi(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_faktur TEXT UNIQUE NOT NULL,
        tanggal_transaksi TEXT NOT NULL,
        id_karyawan INTEGER NOT NULL,
        id_pelanggan INTEGER,
        total_item INTEGER NOT NULL,
        total_belanja REAL NOT NULL,
        nominal_bayar REAL NOT NULL,
        nominal_kembali REAL NOT NULL,
        metode_pembayaran TEXT NOT NULL,
        status_transaksi TEXT DEFAULT 'SELESAI'
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_produk INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        harga_satuan REAL NOT NULL,
        jumlah_qty INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi) REFERENCES transaksi (id) ON DELETE CASCADE
      )
    ''');

    final now = DateTime.now();
    final tgl = now.toIso8601String();
    final kode =
        '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';

    // Contoh transaksi 1: Kopi Susu + Roti Bakar = Rp 33.000
    final idT1 = await db.insert('transaksi', {
      'nomor_faktur': 'INV-$kode-001',
      'tanggal_transaksi': tgl,
      'id_karyawan': 1,
      'id_pelanggan': 1,
      'total_item': 2,
      'total_belanja': 33000,
      'nominal_bayar': 50000,
      'nominal_kembali': 17000,
      'metode_pembayaran': 'TUNAI',
      'status_transaksi': 'SELESAI',
    });
    await db.insert('detail_transaksi', {
      'id_transaksi': idT1,
      'id_produk': 1,
      'nama_produk': 'Kopi Susu Gula Aren 250ml',
      'harga_satuan': 18000,
      'jumlah_qty': 1,
      'subtotal': 18000,
    });
    await db.insert('detail_transaksi', {
      'id_transaksi': idT1,
      'id_produk': 2,
      'nama_produk': 'Roti Bakar Cokelat Keju',
      'harga_satuan': 15000,
      'jumlah_qty': 1,
      'subtotal': 15000,
    });

    // Contoh transaksi 2: Keripik Singkong + Pisang Goreng = Rp 26.000
    final idT2 = await db.insert('transaksi', {
      'nomor_faktur': 'INV-$kode-002',
      'tanggal_transaksi': tgl,
      'id_karyawan': 1,
      'id_pelanggan': 2,
      'total_item': 2,
      'total_belanja': 26000,
      'nominal_bayar': 30000,
      'nominal_kembali': 4000,
      'metode_pembayaran': 'TUNAI',
      'status_transaksi': 'SELESAI',
    });
    await db.insert('detail_transaksi', {
      'id_transaksi': idT2,
      'id_produk': 5,
      'nama_produk': 'Keripik Singkong Pedas Manis',
      'harga_satuan': 12000,
      'jumlah_qty': 1,
      'subtotal': 12000,
    });
    await db.insert('detail_transaksi', {
      'id_transaksi': idT2,
      'id_produk': 6,
      'nama_produk': 'Pisang Goreng Pasir Crispy',
      'harga_satuan': 14000,
      'jumlah_qty': 1,
      'subtotal': 14000,
    });
  }

  // ===== TRANSAKSI POS (MINGGU 14) =====

  // Transaksi ACID: simpan induk, simpan rincian, potong stok.
  // Jika salah satu langkah gagal, semuanya dibatalkan (rollback).
  Future<int> simpanTransaksi(
    Transaksi transaksi,
    List<DetailTransaksi> details,
  ) async {
    final db = await instance.database;
    return await db.transaction<int>((txn) async {
      final idTransaksi = await txn.insert('transaksi', transaksi.toMap());

      for (final item in details) {
        // Cek stok terakhir di database sebelum dipotong
        final rows = await txn.query(
          'produk',
          columns: ['stok'],
          where: 'id = ?',
          whereArgs: [item.idProduk],
        );
        final stokSaatIni = rows.isNotEmpty ? rows.first['stok'] as int : 0;
        if (stokSaatIni < item.jumlahQty) {
          throw Exception(
            'Stok ${item.namaProduk} tidak mencukupi (sisa $stokSaatIni)',
          );
        }

        await txn.insert(
          'detail_transaksi',
          DetailTransaksi(
            idTransaksi: idTransaksi,
            idProduk: item.idProduk,
            namaProduk: item.namaProduk,
            hargaSatuan: item.hargaSatuan,
            jumlahQty: item.jumlahQty,
            subtotal: item.subtotal,
          ).toMap(),
        );

        // Potong stok otomatis
        await txn.rawUpdate('UPDATE produk SET stok = stok - ? WHERE id = ?', [
          item.jumlahQty,
          item.idProduk,
        ]);
      }

      return idTransaksi;
    });
  }

  // Semua faktur + nama kasir + nama pelanggan (JOIN)
  Future<List<Transaksi>> getAllTransaksi() async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT
        t.*,
        k.nama_karyawan AS nama_karyawan,
        p.nama_pelanggan AS nama_pelanggan
      FROM transaksi t
      LEFT JOIN karyawan k ON t.id_karyawan = k.id
      LEFT JOIN pelanggan p ON t.id_pelanggan = p.id
      ORDER BY t.id DESC
    ''');
    return result.map((json) => Transaksi.fromMap(json)).toList();
  }

  Future<List<DetailTransaksi>> getDetailTransaksi(int idTransaksi) async {
    final db = await instance.database;
    final result = await db.query(
      'detail_transaksi',
      where: 'id_transaksi = ?',
      whereArgs: [idTransaksi],
      orderBy: 'id ASC',
    );
    return result.map((json) => DetailTransaksi.fromMap(json)).toList();
  }

  // Ringkasan omzet hari ini (SUM & COUNT)
  Future<Map<String, dynamic>> getRingkasanOmzetHariIni() async {
    final db = await instance.database;
    final now = DateTime.now();
    final todayPrefix =
        '${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total_belanja), 0) AS total_omzet,
        COUNT(*) AS total_transaksi,
        COALESCE(SUM(total_item), 0) AS total_item_terjual
      FROM transaksi
      WHERE tanggal_transaksi LIKE ?
    ''',
      ['$todayPrefix%'],
    );

    if (result.isNotEmpty) {
      return {
        'total_omzet': (result[0]['total_omzet'] as num).toDouble(),
        'total_transaksi': result[0]['total_transaksi'] as int,
        'total_item_terjual': (result[0]['total_item_terjual'] as num).toInt(),
      };
    }
    return {'total_omzet': 0.0, 'total_transaksi': 0, 'total_item_terjual': 0};
  }

  // Nomor faktur unik: INV-YYYYMMDD-001
  Future<String> generateNomorFaktur() async {
    final db = await instance.database;
    final now = DateTime.now();
    final dateCode =
        '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count_today FROM transaksi WHERE nomor_faktur LIKE ?',
      ['INV-$dateCode-%'],
    );

    final count = (result[0]['count_today'] as int? ?? 0) + 1;
    return 'INV-$dateCode-${count.toString().padLeft(3, '0')}';
  }

  // ===== CRUD PELANGGAN (MINGGU 13) =====
  Future<int> insertPelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;
    return await db.insert('pelanggan', pelanggan.toMap());
  }

  Future<List<Pelanggan>> getAllPelanggan() async {
    final db = await instance.database;
    final result = await db.query('pelanggan', orderBy: 'id DESC');
    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  Future<List<Pelanggan>> searchPelanggan(String keyword) async {
    final db = await instance.database;
    final result = await db.query(
      'pelanggan',
      where:
          'nama_pelanggan LIKE ? OR nomor_wa LIKE ? OR kode_pelanggan LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );
    return result.map((json) => Pelanggan.fromMap(json)).toList();
  }

  Future<int> updatePelanggan(Pelanggan pelanggan) async {
    final db = await instance.database;
    return await db.update(
      'pelanggan',
      pelanggan.toMap(),
      where: 'id = ?',
      whereArgs: [pelanggan.id],
    );
  }

  Future<int> deletePelanggan(int id) async {
    final db = await instance.database;
    return await db.delete('pelanggan', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countPelanggan() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as total FROM pelanggan');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ===== CRUD KARYAWAN (MINGGU 12) =====
  Future<int> insertKaryawan(Karyawan karyawan) async {
    final db = await instance.database;
    return await db.insert('karyawan', karyawan.toMap());
  }

  Future<List<Karyawan>> getAllKaryawan() async {
    final db = await instance.database;
    final result = await db.query('karyawan', orderBy: 'id ASC');
    return result.map((json) => Karyawan.fromMap(json)).toList();
  }

  Future<int> updateKaryawan(Karyawan karyawan) async {
    final db = await instance.database;
    return await db.update(
      'karyawan',
      karyawan.toMap(),
      where: 'id = ?',
      whereArgs: [karyawan.id],
    );
  }

  Future<int> deleteKaryawan(int id) async {
    final db = await instance.database;
    return await db.delete('karyawan', where: 'id = ?', whereArgs: [id]);
  }

  // ===== CRUD PRODUK (MINGGU 11) =====
  Future<int> insertProduk(Produk produk) async {
    final db = await instance.database;
    return await db.insert(
      'produk',
      produk.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Produk>> getAllProduk() async {
    final db = await instance.database;
    final result = await db.query('produk', orderBy: 'id DESC');
    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<List<Produk>> getProdukByKategori(String kategori) async {
    final db = await instance.database;
    if (kategori == 'Semua') return await getAllProduk();
    final result = await db.query(
      'produk',
      where: 'kategori = ?',
      whereArgs: [kategori],
      orderBy: 'id DESC',
    );
    return result.map((json) => Produk.fromMap(json)).toList();
  }

  // Cari berdasarkan nama atau kode SKU
  Future<List<Produk>> searchProduk(String keyword) async {
    final db = await instance.database;
    final result = await db.query(
      'produk',
      where: 'nama_produk LIKE ? OR kode_produk LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%'],
      orderBy: 'id DESC',
    );
    return result.map((json) => Produk.fromMap(json)).toList();
  }

  Future<int> updateProduk(Produk produk) async {
    final db = await instance.database;
    return await db.update(
      'produk',
      produk.toMap(),
      where: 'id = ?',
      whereArgs: [produk.id],
    );
  }

  Future<int> deleteProduk(int id) async {
    final db = await instance.database;
    return await db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countProduk() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as total FROM produk');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
