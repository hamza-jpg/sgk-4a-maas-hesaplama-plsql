-- ============================================================================
-- 02_seed_data.sql
-- Başlangıç Verileri: 20 Personel (10 hazır + 10 ek), 2025-2026 Sözleşmeleri
-- ve 2025-2026 Gelir Vergisi Dilimleri
-- ============================================================================
-- Notlar:
-- 1. sozlesmeler.sql içindeki "engelli" sütun adı hatası "departman" olarak
--    ve 5. personelden sonraki noktalı virgül hatası düzeltilmiştir.
-- 2. personeller.sql NOT2 gereği en az 10 ilave personel (sicil 000112..000121)
--    ve her biri için 2025 & 2026 sözleşme satırları eklenmiştir.
-- 3. PERSONEL_ID otomatik (IDENTITY) üretildiği için sözleşmeler sabit ID
--    yerine SICIL_NO üzerinden PERSONEL tablosuna bağlanır. Böylece ID'ler
--    1'den başlamasa veya sıra değişse de sözleşmeler doğru kişiye gider.
-- 4. 01_schema.sql ile oluşturulmuş boş tablolara yüklenmek üzere yazılmıştır.
-- ============================================================================

SET FEEDBACK OFF

-- İstemci karakter seti kontrolü:
-- Personel adlarında Türkçe karakterler var. İstemci (ör. Windows'ta SQL*Plus)
-- dosyayı UTF-8 olarak iletmezse adlar veritabanına bozuk yazılır ve bu sonradan
-- fark edilmez. Bu yüzden veri yüklenmeden önce, dosyadaki Türkçe harfler
-- istemci kodlamasından bağımsız UNISTR karşılıklarıyla karşılaştırılır.
-- Hata mesajı bilerek ASCII'dir (bozuk kodlamada da okunabilsin diye).
BEGIN
    IF 'ğüşıöçĞÜŞİÖÇ' <> UNISTR('\011F\00FC\015F\0131\00F6\00E7\011E\00DC\015E\0130\00D6\00C7') THEN
        RAISE_APPLICATION_ERROR(
            -20902,
            'Turkce karakterler veritabanina bozuk iletiliyor. SQL*Plus kullaniyorsaniz '
            || 'calistirmadan once NLS_LANG=AMERICAN_AMERICA.AL32UTF8 ayarlayin '
            || '(README > Docker olmadan).'
        );
    END IF;
END;
/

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

-- 2. SOZLESME Kayıtları (2025 & 2026) — sicil_no ile eşleştirilerek eklenir
-- Not: 000119 (30.000 TL) istisna sınırının altındaki vergi senaryosunu,
--      000120 (135.000 TL) ve 000116 (112.000 TL) üst vergi dilimi geçişlerini test eder.
INSERT INTO sozlesme (personel_id, yil, brut_maas, departman)
SELECT p.personel_id, v.yil, v.brut_maas, v.departman
  FROM (
        SELECT '000101' AS sicil_no, 2025 AS yil,   45000.00 AS brut_maas, 'MUHASEBE' AS departman FROM dual
        UNION ALL SELECT '000101', 2026,   52500.00, 'MUHASEBE' FROM dual
        UNION ALL SELECT '000102', 2025,   38750.50, 'FINANS' FROM dual
        UNION ALL SELECT '000102', 2026,   61000.00, 'FINANS' FROM dual
        UNION ALL SELECT '000103', 2025,   42300.00, 'MUHASEBE' FROM dual
        UNION ALL SELECT '000103', 2026,   75000.00, 'MUHASEBE' FROM dual
        UNION ALL SELECT '000104', 2025,   53000.00, 'URETIM' FROM dual
        UNION ALL SELECT '000104', 2026,   88500.00, 'URETIM' FROM dual
        UNION ALL SELECT '000106', 2025,   86000.00, 'YONETIM' FROM dual
        UNION ALL SELECT '000106', 2026,  120000.00, 'YONETIM' FROM dual
        UNION ALL SELECT '000107', 2025,   35000.00, 'MUHASEBE' FROM dual
        UNION ALL SELECT '000107', 2026,   50000.00, 'MUHASEBE' FROM dual
        UNION ALL SELECT '000108', 2025,   48750.00, 'FINANS' FROM dual
        UNION ALL SELECT '000108', 2026,   65000.00, 'FINANS' FROM dual
        UNION ALL SELECT '000109', 2025,   52000.00, 'MUHASEBE' FROM dual
        UNION ALL SELECT '000109', 2026,   78000.00, 'MUHASEBE' FROM dual
        UNION ALL SELECT '000110', 2025,   48000.00, 'URETIM' FROM dual
        UNION ALL SELECT '000110', 2026,   81500.00, 'URETIM' FROM dual
        UNION ALL SELECT '000111', 2025,   69000.00, 'YONETIM' FROM dual
        UNION ALL SELECT '000111', 2026,  100000.00, 'YONETIM' FROM dual
        UNION ALL SELECT '000112', 2025,   44000.00, 'BT' FROM dual
        UNION ALL SELECT '000112', 2026,   68000.00, 'BT' FROM dual
        UNION ALL SELECT '000113', 2025,   62000.00, 'BT' FROM dual
        UNION ALL SELECT '000113', 2026,   94000.00, 'BT' FROM dual
        UNION ALL SELECT '000114', 2025,   39000.00, 'IK' FROM dual
        UNION ALL SELECT '000114', 2026,   56000.00, 'IK' FROM dual
        UNION ALL SELECT '000115', 2025,   58000.00, 'URETIM' FROM dual
        UNION ALL SELECT '000115', 2026,   84000.00, 'URETIM' FROM dual
        UNION ALL SELECT '000116', 2025,   78000.00, 'FINANS' FROM dual
        UNION ALL SELECT '000116', 2026,  112000.00, 'FINANS' FROM dual
        UNION ALL SELECT '000117', 2025,   46500.00, 'MUHASEBE' FROM dual
        UNION ALL SELECT '000117', 2026,   63500.00, 'MUHASEBE' FROM dual
        UNION ALL SELECT '000118', 2025,   51000.00, 'BT' FROM dual
        UNION ALL SELECT '000118', 2026,   72000.00, 'BT' FROM dual
        UNION ALL SELECT '000119', 2025,   26000.00, 'IK' FROM dual
        UNION ALL SELECT '000119', 2026,   30000.00, 'IK' FROM dual
        UNION ALL SELECT '000120', 2025,   95000.00, 'YONETIM' FROM dual
        UNION ALL SELECT '000120', 2026,  135000.00, 'YONETIM' FROM dual
        UNION ALL SELECT '000121', 2025,   54000.00, 'URETIM' FROM dual
        UNION ALL SELECT '000121', 2026,   79000.00, 'URETIM' FROM dual
       ) v
  JOIN personel p
    ON p.sicil_no = v.sicil_no;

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

SET FEEDBACK ON

-- Yükleme doğrulaması: her personelin 2025 ve 2026 sözleşmesi olmalı
DECLARE
    v_eksik PLS_INTEGER;
BEGIN
    SELECT COUNT(*)
      INTO v_eksik
      FROM personel p
     CROSS JOIN (SELECT 2025 AS yil FROM dual UNION ALL SELECT 2026 FROM dual) y
     WHERE NOT EXISTS (SELECT 1 FROM sozlesme s
                        WHERE s.personel_id = p.personel_id AND s.yil = y.yil);
    IF v_eksik > 0 THEN
        RAISE_APPLICATION_ERROR(-20901, v_eksik || ' personel/yıl için sözleşme eksik.');
    END IF;
END;
/

SELECT 'PERSONEL'    AS tablo, COUNT(*) AS kayit_sayisi FROM personel
UNION ALL
SELECT 'SOZLESME'    AS tablo, COUNT(*) AS kayit_sayisi FROM sozlesme
UNION ALL
SELECT 'VERGI_DILIM' AS tablo, COUNT(*) AS kayit_sayisi FROM vergi_dilim;
