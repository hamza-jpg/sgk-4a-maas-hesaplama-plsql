-- ============================================================================
-- 02_seed_data.sql
-- Başlangıç Verileri: 20 Personel (10 hazır + 10 ek), 2025-2026 Sözleşmeleri
-- ve 2025-2026 Gelir Vergisi Dilimleri
-- ============================================================================
-- Notlar:
-- 1. sozlesmeler.sql içindeki "engelli" sütun adı hatası "departman" olarak
--    ve 5. personelden sonraki noktalı virgül hatası düzeltilmiştir.
-- 2. personeller.sql NOT2 gereği en az 10 ilave personel (ID 11..20) ve her
--    biri için 2025 & 2026 sözleşme satırları eklenmiştir.
-- 3. PERSONEL_ID otomatik (IDENTITY) üretildiği için sözleşme kayıtları
--    doğrudan sicil_no eşleştirmesiyle de garanti altına alınabilir; burada
--    temiz şema kurulumu sonrası 1..20 ID sıralaması birebir eşleşmektedir.
-- ============================================================================

-- 1. PERSONEL Kayıtları (1-10: Hazır Personeller)
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000101', 'Ahmet',   'Yılmaz',   DATE '1990-05-23', '12345678901', '+905321234567');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000102', 'Mehmet',  'Demir',    DATE '1985-11-12', '23456789012', '+905439876543');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000103', 'Zeynep',  'Kaya',     DATE '1998-02-14', '34567890123', '+905459976543');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000104', 'Ali',     'Çelik',    DATE '1990-06-21', '45678901234', '+905427376543');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000106', 'Elif',    'Şahin',    DATE '1992-03-17', '56789012345', '+905000000106');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000107', 'Burak',   'Aydın',    DATE '1988-08-29', '67890123456', '+905000000107');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000108', 'Selin',   'Arslan',   DATE '1995-12-05', '78901234567', '+905000000108');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000109', 'Emre',    'Doğan',    DATE '1983-01-21', '89012345678', '+905000000109');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000110', 'Merve',   'Koç',      DATE '2000-06-11', '90123456789', '+905000000110');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000111', 'Can',     'Öztürk',   DATE '1979-10-30', '11223344556', '+905000000111');

-- PERSONEL Kayıtları (11-20: Ödev Gereği Eklenen 10 İlave Personel)
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000112', 'Deniz',   'Yıldız',   DATE '1994-04-18', '22334455667', '+905320000112');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000113', 'Kerem',   'Aksoy',    DATE '1987-09-03', '33445566778', '+905330000113');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000114', 'Ece',     'Karaca',   DATE '1996-07-25', '44556677889', '+905340000114');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000115', 'Onur',    'Polat',    DATE '1984-02-11', '55667788990', '+905350000115');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000116', 'Ayşe',    'Korkmaz',  DATE '1991-11-19', '66778899001', '+905360000116');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000117', 'Mert',    'Yalçın',   DATE '1989-08-08', '77889900112', '+905370000117');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000118', 'Seda',    'Güneş',    DATE '1997-01-30', '88990011223', '+905380000118');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000119', 'Tarık',   'Bulut',    DATE '1981-05-14', '99001122334', '+905390000119');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000120', 'Büşra',   'Erdoğan',  DATE '1999-10-02', '10203040506', '+905410000120');
INSERT INTO personel (sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no) VALUES ('000121', 'Hakan',   'Taş',      DATE '1986-03-27', '20304050607', '+905420000121');

-- 2. SOZLESME Kayıtları (Personel 1-10: Hazır Veriler, 2025 & 2026)
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (1,  2025,  45000.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (1,  2026,  52500.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (2,  2025,  38750.50, 'FINANS');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (2,  2026,  61000.00, 'FINANS');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (3,  2025,  42300.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (3,  2026,  75000.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (4,  2025,  53000.00, 'URETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (4,  2026,  88500.00, 'URETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (5,  2025,  86000.00, 'YONETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (5,  2026, 120000.00, 'YONETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (6,  2025,  35000.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (6,  2026,  50000.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (7,  2025,  48750.00, 'FINANS');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (7,  2026,  65000.00, 'FINANS');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (8,  2025,  52000.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (8,  2026,  78000.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (9,  2025,  48000.00, 'URETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (9,  2026,  81500.00, 'URETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (10, 2025,  69000.00, 'YONETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (10, 2026, 100000.00, 'YONETIM');

-- SOZLESME Kayıtları (Personel 11-20: İlave Personeller, 2025 & 2026)
-- Not: Personel 18 (30.000 TL) istisna sınırının altındaki vergi senaryosunu,
--      Personel 19 (135.000 TL) ve 15 (112.000 TL) üst vergi dilimi geçişlerini test eder.
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (11, 2025,  44000.00, 'BT');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (11, 2026,  68000.00, 'BT');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (12, 2025,  62000.00, 'BT');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (12, 2026,  94000.00, 'BT');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (13, 2025,  39000.00, 'IK');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (13, 2026,  56000.00, 'IK');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (14, 2025,  58000.00, 'URETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (14, 2026,  84000.00, 'URETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (15, 2025,  78000.00, 'FINANS');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (15, 2026, 112000.00, 'FINANS');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (16, 2025,  46500.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (16, 2026,  63500.00, 'MUHASEBE');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (17, 2025,  51000.00, 'BT');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (17, 2026,  72000.00, 'BT');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (18, 2025,  26000.00, 'IK');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (18, 2026,  30000.00, 'IK');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (19, 2025,  95000.00, 'YONETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (19, 2026, 135000.00, 'YONETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (20, 2025,  54000.00, 'URETIM');
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman) VALUES (20, 2026,  79000.00, 'URETIM');

-- 3. VERGI_DILIM Kayıtları (2025 & 2026)
INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2025,       0.00,  158000.00, 15);
INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2025,  158000.00,  330000.00, 20);
INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2025,  330000.00, 1200000.00, 27);
INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2025, 1200000.00, 4300000.00, 35);
INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2025, 4300000.00, 9999999.00, 40);

INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2026,       0.00,  190000.00, 15);
INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2026,  190000.00,  400000.00, 20);
INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2026,  400000.00, 1500000.00, 27);
INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2026, 1500000.00, 5300000.00, 35);
INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2026, 5300000.00, 9999999.00, 40);

COMMIT;

SELECT 'PERSONEL'    AS tablo, COUNT(*) AS kayit_sayisi FROM personel
UNION ALL
SELECT 'SOZLESME'    AS tablo, COUNT(*) AS kayit_sayisi FROM sozlesme
UNION ALL
SELECT 'VERGI_DILIM' AS tablo, COUNT(*) AS kayit_sayisi FROM vergi_dilim;
