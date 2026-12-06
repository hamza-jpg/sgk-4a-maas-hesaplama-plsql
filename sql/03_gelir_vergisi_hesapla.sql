-- ============================================================================
-- 03_gelir_vergisi_hesapla.sql
-- GELIR_VERGISI_HESAPLA Fonksiyonu (Parçalı / Kademeli Vergi Dilimi Hesabı)
-- ============================================================================
-- İş Kuralları:
-- 1. Parçalı (Kademeli) Dilim Geçişi:
--    Bir ayda kümülatif matrah bir dilim sınırını (örn. 2026'da 190.000 TL)
--    aşarsa, bu ayın matrahının tamamı üst orandan vergilendirilmez.
--    Önceki kümülatif matrah (p_kum_vergi_matrahi - p_vergi_matrahi) ile
--    yeni kümülatif matrah (p_kum_vergi_matrahi) arasındaki aralık, çakışan
--    her vergi dilimine paylaştırılarak ilgili dilimin oranıyla çarpılır.
--
-- 2. Dilim Sınırı Kuralı:
--    VERGI_DILIM tablosunda dilim_1 ve dilim_2 uç noktaları ortaktır
--    (örn. 0..190.000 ve 190.000..400.000).
--    (v_onceki_kum, p_kum_vergi_matrahi] yarım-açık aralığı ile
--    "NVL(dilim_2, p_kum) > v_onceki_kum AND dilim_1 < p_kum" koşulu
--    kullanıldığı için tam sınır değerinde (190.000) çift eşleşme olmaz.
--
-- 3. Yuvarlama:
--    BORDRO sütunları NUMBER(12,2) olduğu için sonuç 2 ondalığa yuvarlanır.
-- ============================================================================

CREATE OR REPLACE FUNCTION gelir_vergisi_hesapla (
    p_yil               IN NUMBER,
    p_vergi_matrahi     IN NUMBER,
    p_kum_vergi_matrahi IN NUMBER
) RETURN NUMBER IS
    v_onceki_kum    NUMBER(14,2);
    v_alt_sinir     NUMBER(14,2);
    v_ust_sinir     NUMBER(14,2);
    v_dilim_matrah  NUMBER(14,2);
    v_toplam_vergi  NUMBER(14,4) := 0;
    v_dilim_bulundu BOOLEAN := FALSE;
BEGIN
    -- Temel girdi doğrulamaları
    IF p_yil IS NULL OR p_vergi_matrahi IS NULL OR p_kum_vergi_matrahi IS NULL THEN
        RAISE_APPLICATION_ERROR(-20010, 'Parametreler NULL olamaz.');
    END IF;

    IF p_vergi_matrahi <= 0 THEN
        RETURN 0;
    END IF;

    IF p_kum_vergi_matrahi < p_vergi_matrahi THEN
        RAISE_APPLICATION_ERROR(
            -20011,
            'Kümülatif vergi matrahı (' || p_kum_vergi_matrahi ||
            ') aylık matrahtan (' || p_vergi_matrahi || ') küçük olamaz.'
        );
    END IF;

    -- Bu ay hariç yıl başından önceki aya kadar biriken kümülatif matrah
    v_onceki_kum := p_kum_vergi_matrahi - p_vergi_matrahi;

    -- (v_onceki_kum, p_kum_vergi_matrahi] aralığıyla kesişen tüm vergi dilimlerini gez
    FOR r IN (
        SELECT dilim_1,
               dilim_2,
               oran
          FROM vergi_dilim
         WHERE yil = p_yil
           AND NVL(dilim_2, p_kum_vergi_matrahi) > v_onceki_kum
           AND dilim_1 < p_kum_vergi_matrahi
         ORDER BY dilim_1 ASC
    ) LOOP
        v_dilim_bulundu := TRUE;

        -- Kesişim aralığının alt ve üst sınırları
        v_alt_sinir    := GREATEST(v_onceki_kum, r.dilim_1);
        v_ust_sinir    := LEAST(p_kum_vergi_matrahi, NVL(r.dilim_2, p_kum_vergi_matrahi));
        v_dilim_matrah := v_ust_sinir - v_alt_sinir;

        IF v_dilim_matrah > 0 THEN
            v_toplam_vergi := v_toplam_vergi + (v_dilim_matrah * (r.oran / 100));
        END IF;
    END LOOP;

    IF NOT v_dilim_bulundu THEN
        RAISE_APPLICATION_ERROR(
            -20012,
            p_yil || ' yılı ve ' || p_kum_vergi_matrahi ||
            ' kümülatif matrahı için VERGI_DILIM kaydı bulunamadı.'
        );
    END IF;

    RETURN ROUND(v_toplam_vergi, 2);
END gelir_vergisi_hesapla;
/

SHOW ERRORS FUNCTION gelir_vergisi_hesapla;

-- ============================================================================
-- Birim Testleri (DUAL tablosu üzerinden doğrulama)
-- ============================================================================
SET LINESIZE 140
COLUMN senaryo FORMAT A42
COLUMN hesaplanan_gv FORMAT 999,990.00
COLUMN beklenen_gv   FORMAT 999,990.00

SELECT 'PDF Sayfa 2 Ornegi (34K, kum 204K)' AS senaryo,
       gelir_vergisi_hesapla(2026, 34000, 204000) AS hesaplanan_gv,
       5800.00 AS beklenen_gv
  FROM dual
UNION ALL
SELECT 'Alt Dilim %15 (44.625K, kum 180K)',
       gelir_vergisi_hesapla(2026, 44625, 180000),
       6693.75
  FROM dual
UNION ALL
SELECT 'Tam Sinir 190K (44.625K, kum 190K)',
       gelir_vergisi_hesapla(2026, 44625, 190000),
       6693.75
  FROM dual
UNION ALL
SELECT 'Dilim Asimi Parcali (44.625K, kum 200K)',
       gelir_vergisi_hesapla(2026, 44625, 200000),
       7193.75
  FROM dual
UNION ALL
SELECT 'Tamamen %20 Dilimi (44.625K, kum 240K)',
       gelir_vergisi_hesapla(2026, 44625, 240000),
       8925.00
  FROM dual;
