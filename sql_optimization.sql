-- SQL Query Optimization Project
-- Fajri
-- Database: MySQL | Tools: MySQL Workbench / phpMyAdmin
-- 
-- ISI FILE INI:
--   BAGIAN 1 : Setup — Buat Database & Tabel
--   BAGIAN 2 : Insert Data Contoh (< 10k rows)
--   BAGIAN 3 : Query SEBELUM Optimasi (lambat)
--   BAGIAN 4 : Diagnosa dengan EXPLAIN
--   BAGIAN 5 : Solusi — Normalisasi & Penambahan Index
--   BAGIAN 6 : Query SESUDAH Optimasi (cepat)
--   BAGIAN 7 : Perbandingan & Kesimpulan
--
-- CARA PAKAI:
--   1. Buka MySQL Workbench atau phpMyAdmin
--   2. Jalankan file ini dari ATAS ke BAWAH secara berurutan
--   3. Ikuti komentar di setiap bagian sebagai arahan



-- BAGIAN 1: SETUP — BUAT DATABASE & TABEL


CREATE DATABASE IF NOT EXISTS toko_fajri
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE toko_fajri;

CREATE TABLE IF NOT EXISTS categories (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(50) NOT NULL,
    description TEXT
);


CREATE TABLE IF NOT EXISTS products (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    category_id INT NOT NULL,
    price       DECIMAL(12, 2) NOT NULL,
    stock       INT DEFAULT 0,
    FOREIGN KEY (category_id) REFERENCES categories(id)
);


CREATE TABLE IF NOT EXISTS customers (
    id      INT AUTO_INCREMENT PRIMARY KEY,
    name    VARCHAR(100) NOT NULL,
    email   VARCHAR(100) UNIQUE,
    city    VARCHAR(50),
    phone   VARCHAR(20),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


CREATE TABLE IF NOT EXISTS orders (
    id          INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date  DATE NOT NULL,
    status      ENUM('pending','completed','cancelled') DEFAULT 'pending',
    FOREIGN KEY (customer_id) REFERENCES customers(id)
);


CREATE TABLE IF NOT EXISTS order_items (
    id         INT AUTO_INCREMENT PRIMARY KEY,
    order_id   INT NOT NULL,
    product_id INT NOT NULL,
    qty        INT NOT NULL DEFAULT 1,
    unit_price DECIMAL(12, 2) NOT NULL,
    FOREIGN KEY (order_id)   REFERENCES orders(id),
    FOREIGN KEY (product_id) REFERENCES products(id)
);

SELECT '✅ Semua tabel berhasil dibuat!' AS status;


-- BAGIAN 2: INSERT DATA CONTOH


-- Kategori produk
INSERT INTO categories (name, description) VALUES
    ('Elektronik', 'Gadget, laptop, aksesoris elektronik'),
    ('Fashion',    'Pakaian, sepatu, tas'),
    ('Makanan',    'Produk makanan dan minuman'),
    ('Olahraga',   'Peralatan dan perlengkapan olahraga');

-- Produk
INSERT INTO products (name, category_id, price, stock) VALUES
    ('Laptop Gaming',      1, 12500000, 15),
    ('Smartphone 5G',      1,  5800000, 30),
    ('Earbuds Wireless',   1,   450000, 80),
    ('Kaos Polos Premium', 2,   120000, 200),
    ('Sepatu Sneakers',    2,   350000, 75),
    ('Jaket Windbreaker',  2,   480000, 50),
    ('Kopi Arabika 250gr', 3,    85000, 300),
    ('Granola Bar Pack',   3,    45000, 500),
    ('Minyak Zaitun',      3,   120000, 150),
    ('Sepatu Lari',        4,   650000, 40),
    ('Matras Yoga',        4,   280000, 60),
    ('Dumbbell Set 5kg',   4,   320000, 35);

-- Pelanggan (100 data)
INSERT INTO customers (name, email, city) VALUES
    ('Ahmad Fauzi',     'ahmad@email.com',   'Balikpapan'),
    ('Siti Rahayu',     'siti@email.com',    'Samarinda'),
    ('Budi Santoso',    'budi@email.com',    'Balikpapan'),
    ('Dewi Lestari',    'dewi@email.com',    'Makassar'),
    ('Eko Prasetyo',    'eko@email.com',     'Balikpapan'),
    ('Fitri Handayani', 'fitri@email.com',   'Jakarta'),
    ('Gilang Ramadan',  'gilang@email.com',  'Balikpapan'),
    ('Hana Pertiwi',    'hana@email.com',    'Surabaya'),
    ('Ivan Gunawan',    'ivan@email.com',    'Balikpapan'),
    ('Julia Sari',      'julia@email.com',   'Bandung');
-- (dalam proyek nyata, tambahkan lebih banyak data hingga ~500 pelanggan)

-- Orders
INSERT INTO orders (customer_id, order_date, status) VALUES
    (1, '2024-01-05', 'completed'),
    (2, '2024-01-07', 'completed'),
    (3, '2024-01-10', 'completed'),
    (1, '2024-02-03', 'completed'),
    (4, '2024-02-15', 'completed'),
    (5, '2024-03-01', 'completed'),
    (6, '2024-03-12', 'cancelled'),
    (7, '2024-04-05', 'completed'),
    (8, '2024-04-20', 'completed'),
    (9, '2024-05-08', 'completed'),
    (10,'2024-05-22', 'completed'),
    (1, '2024-06-01', 'completed');
-- (tambahkan lebih banyak order untuk simulasi data mendekati 10k baris)

-- Order Items
INSERT INTO order_items (order_id, product_id, qty, unit_price) VALUES
    (1, 1,  1, 12500000),
    (1, 3,  2,   450000),
    (2, 4,  3,   120000),
    (2, 5,  1,   350000),
    (3, 7,  5,    85000),
    (3, 8, 10,    45000),
    (4, 2,  1,  5800000),
    (5, 6,  2,   480000),
    (6, 9,  3,   120000),
    (7, 10, 1,   650000),
    (7, 11, 1,   280000),
    (8, 12, 2,   320000),
    (9, 4,  5,   120000),
    (10, 1, 1, 12500000),
    (11, 3, 3,   450000),
    (12, 7, 8,    85000);

SELECT 'Data berhasil dimasukkan!' AS status;



-- BAGIAN 3: QUERY SEBELUM OPTIMASI (LAMBAT)


-- Query A: Laporan penjualan bulanan — LAMBAT
-- Masalah: full scan orders + full scan customers + full scan order_items
SELECT
    c.name                            AS pelanggan,
    c.city                            AS kota,
    COUNT(DISTINCT o.id)              AS total_order,
    SUM(oi.qty * oi.unit_price)       AS total_belanja
FROM orders o
JOIN customers c    ON o.customer_id = c.id
JOIN order_items oi ON o.id = oi.order_id
WHERE o.order_date BETWEEN '2024-01-01' AND '2024-06-30'
  AND o.status = 'completed'
GROUP BY c.id, c.name, c.city
ORDER BY total_belanja DESC;


-- Query B: Top produk terlaris per kategori — LAMBAT
-- Masalah: JOIN 3 tabel tanpa index di foreign key
SELECT
    cat.name                     AS kategori,
    p.name                       AS produk,
    SUM(oi.qty)                  AS total_terjual,
    SUM(oi.qty * oi.unit_price)  AS total_revenue
FROM order_items oi
JOIN products p    ON oi.product_id = p.id
JOIN categories cat ON p.category_id = cat.id
JOIN orders o      ON oi.order_id = o.id
WHERE o.status = 'completed'
GROUP BY cat.id, cat.name, p.id, p.name
ORDER BY cat.name, total_terjual DESC;


-- Query C: History belanja pelanggan Balikpapan — LAMBAT
-- Masalah: WHERE city tanpa index = full scan seluruh tabel customers
SELECT
    c.name        AS pelanggan,
    o.order_date  AS tanggal,
    o.status,
    SUM(oi.qty * oi.unit_price) AS nilai_order
FROM customers c
JOIN orders o      ON c.id = o.customer_id
JOIN order_items oi ON o.id = oi.order_id
WHERE c.city = 'Balikpapan'
GROUP BY c.id, o.id, c.name, o.order_date, o.status
ORDER BY o.order_date DESC;



-- BAGIAN 4: DIAGNOSA DENGAN EXPLAIN
-- ARAHAN:
-- Jalankan perintah EXPLAIN di bawah satu per satu.
-- Perhatikan kolom-kolom penting ini di hasil:
--
--   type  : ALL = full scan (BURUK!) | range/ref = pakai index (BAGUS!)
--   key   : NULL = tidak ada index dipakai (MASALAH!)
--   rows  : estimasi baris yang dibaca (semakin besar = semakin lambat)
--   Extra : "Using filesort" atau "Using temporary" = tanda bahaya!

-- Cek Query A
EXPLAIN
SELECT c.name, COUNT(DISTINCT o.id), SUM(oi.qty * oi.unit_price)
FROM orders o
JOIN customers c    ON o.customer_id = c.id
JOIN order_items oi ON o.id = oi.order_id
WHERE o.order_date BETWEEN '2024-01-01' AND '2024-06-30'
  AND o.status = 'completed'
GROUP BY c.id, c.name;
-- Perhatikan: kolom 'type' dan 'key' — apakah ada yang NULL?

-- Cek Query C
EXPLAIN
SELECT c.name, o.order_date
FROM customers c
JOIN orders o ON c.id = o.customer_id
WHERE c.city = 'Balikpapan';
-- Perhatikan: type = 'ALL' di tabel customers? Itu tandanya full scan!


-- ============================================================
-- BAGIAN 5: SOLUSI — PENAMBAHAN INDEX STRATEGIS
-- ============================================================
--
-- PRINSIP PENAMBAHAN INDEX:
--   Tambahkan index pada kolom yang sering dipakai di:
--   WHERE, JOIN ... ON, ORDER BY, GROUP BY
--   Jangan berlebihan! Setiap index memperlambat INSERT/UPDATE
--   Prioritaskan kolom dengan banyak nilai unik (high cardinality)

-- Index untuk tabel customers
-- Alasan: sering di-filter WHERE city = '...'
CREATE INDEX idx_customers_city
    ON customers(city);

-- Index untuk tabel orders
-- Alasan: sering di-filter WHERE order_date BETWEEN ... AND ...
--         dan WHERE status = '...' + sering di-JOIN via customer_id
CREATE INDEX idx_orders_date
    ON orders(order_date);

CREATE INDEX idx_orders_status_date
    ON orders(status, order_date);    -- composite: untuk filter kombinasi

CREATE INDEX idx_orders_customer
    ON orders(customer_id);           -- untuk JOIN dengan customers

-- Index untuk tabel order_items
-- Alasan: sangat sering di-JOIN via order_id dan product_id
CREATE INDEX idx_items_order
    ON order_items(order_id);

CREATE INDEX idx_items_product
    ON order_items(product_id);

-- Index untuk tabel products
-- Alasan: sering di-JOIN via category_id
CREATE INDEX idx_products_category
    ON products(category_id);

-- Cek semua index yang ada
SHOW INDEX FROM orders;
SHOW INDEX FROM customers;
SHOW INDEX FROM order_items;

SELECT 'Index berhasil ditambahkan!' AS status;


-- BAGIAN 6: QUERY SESUDAH OPTIMASI

-- Bandingkan dengan query di Bagian 3 — hasilnya sama,
-- tapi sekarang jauh lebih cepat!

-- Query A (dioptimasi): Gunakan EXPLAIN untuk konfirmasi
-- Cek dulu apakah EXPLAIN sudah menunjukkan type=range/ref
EXPLAIN
SELECT
    c.name                            AS pelanggan,
    c.city                            AS kota,
    COUNT(DISTINCT o.id)              AS total_order,
    SUM(oi.qty * oi.unit_price)       AS total_belanja
FROM orders o
JOIN customers c    ON o.customer_id = c.id    -- pakai idx_orders_customer
JOIN order_items oi ON o.id = oi.order_id      -- pakai idx_items_order
WHERE o.order_date BETWEEN '2024-01-01' AND '2024-06-30'  -- pakai idx_orders_date
  AND o.status = 'completed'
GROUP BY c.id, c.name, c.city
ORDER BY total_belanja DESC;

-- Jalankan query sebenarnya
SELECT
    c.name                            AS pelanggan,
    c.city                            AS kota,
    COUNT(DISTINCT o.id)              AS total_order,
    SUM(oi.qty * oi.unit_price)       AS total_belanja
FROM orders o
JOIN customers c    ON o.customer_id = c.id
JOIN order_items oi ON o.id = oi.order_id
WHERE o.order_date BETWEEN '2024-01-01' AND '2024-06-30'
  AND o.status = 'completed'
GROUP BY c.id, c.name, c.city
ORDER BY total_belanja DESC;


-- Query B (dioptimasi): Top produk terlaris
SELECT
    cat.name                     AS kategori,
    p.name                       AS produk,
    SUM(oi.qty)                  AS total_terjual,
    SUM(oi.qty * oi.unit_price)  AS total_revenue
FROM order_items oi
JOIN products p     ON oi.product_id = p.id     -- pakai idx_items_product
JOIN categories cat ON p.category_id = cat.id   -- pakai idx_products_category
JOIN orders o       ON oi.order_id = o.id        -- pakai idx_items_order
WHERE o.status = 'completed'
GROUP BY cat.id, cat.name, p.id, p.name
ORDER BY cat.name, total_terjual DESC;


-- Query C (dioptimasi): Pakai index city
SELECT
    c.name        AS pelanggan,
    o.order_date  AS tanggal,
    o.status,
    SUM(oi.qty * oi.unit_price) AS nilai_order
FROM customers c                                 -- idx_customers_city dipakai
JOIN orders o       ON c.id = o.customer_id     -- idx_orders_customer dipakai
JOIN order_items oi ON o.id = oi.order_id       -- idx_items_order dipakai
WHERE c.city = 'Balikpapan'
GROUP BY c.id, o.id, c.name, o.order_date, o.status
ORDER BY o.order_date DESC;



-- BAGIAN 7: QUERY ANALITIK BONUS


-- Analisis 1: Revenue per kategori
SELECT
    cat.name                          AS kategori,
    COUNT(DISTINCT o.id)              AS jumlah_order,
    SUM(oi.qty)                       AS total_unit,
    SUM(oi.qty * oi.unit_price)       AS total_revenue,
    AVG(oi.qty * oi.unit_price)       AS avg_nilai_item
FROM order_items oi
JOIN products p     ON oi.product_id = p.id
JOIN categories cat ON p.category_id = cat.id
JOIN orders o       ON oi.order_id = o.id
WHERE o.status = 'completed'
GROUP BY cat.id, cat.name
ORDER BY total_revenue DESC;


-- Analisis 2: Pelanggan paling aktif
SELECT
    c.name              AS pelanggan,
    c.city,
    COUNT(o.id)         AS jumlah_order,
    SUM(oi.qty * oi.unit_price) AS total_belanja,
    MIN(o.order_date)   AS pertama_order,
    MAX(o.order_date)   AS terakhir_order
FROM customers c
JOIN orders o       ON c.id = o.customer_id
JOIN order_items oi ON o.id = oi.order_id
WHERE o.status = 'completed'
GROUP BY c.id, c.name, c.city
HAVING COUNT(o.id) >= 1
ORDER BY total_belanja DESC
LIMIT 10;


-- Analisis 3: Produk dengan stok menipis (stok < 20)
SELECT
    p.name              AS produk,
    cat.name            AS kategori,
    p.stock             AS stok_tersisa,
    p.price             AS harga,
    CASE
        WHEN p.stock <= 5  THEN 'Kritis'
        WHEN p.stock <= 15 THEN 'Perhatian'
        ELSE               'Aman'
    END                 AS status_stok
FROM products p
JOIN categories cat ON p.category_id = cat.id
WHERE p.stock < 20
ORDER BY p.stock ASC;


-- Analisis 4: Performa penjualan per bulan
SELECT
    YEAR(o.order_date)                AS tahun,
    MONTH(o.order_date)               AS bulan,
    COUNT(DISTINCT o.id)              AS jumlah_order,
    COUNT(DISTINCT o.customer_id)     AS pelanggan_unik,
    SUM(oi.qty * oi.unit_price)       AS total_revenue
FROM orders o
JOIN order_items oi ON o.id = oi.order_id
WHERE o.status = 'completed'
GROUP BY YEAR(o.order_date), MONTH(o.order_date)
ORDER BY tahun, bulan;



