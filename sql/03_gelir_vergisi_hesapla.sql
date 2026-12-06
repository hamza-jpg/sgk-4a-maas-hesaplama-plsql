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
--    (Ödev dokümanı Bölüm 5 tek oranlı bir tarif verir; Bölüm 4'teki
--    34.000 TL / 204.000 TL örneği ise parçalı hesap ister. Örnekle ve
--    mevzuatla uyumlu olan parçalı hesap esas alınmıştır.)
--
-- 2. Dilim Sınırı Kuralı:
--    VERGI_DILIM tablosunda dilim_1 ve dilim_2 uç noktaları ortaktır
--    (örn. 0..190.000 ve 190.000..400.000).
--    (v_onceki_kum, p_kum_vergi_matrahi] yarım-açık aralığı ile
--    "ust_sinir > v_onceki_kum AND dilim_1 < p_kum" koşulu kullanıldığı
--    için tam sınır değerinde (190.000) çift eşleşme olmaz.
--
-- 3. Son Dilim Açık Uçludur:
--    Tablodaki son dilimin üst sınırı (9.999.999) bir veri sınırıdır,
--    vergi sınırı değildir. O yılın en yüksek dilimi üst sınırsız kabul
--    edilir; aksi halde bu tutarın üzerindeki matrah vergisiz kalırdı.
--
-- 4. Kapsam Kontrolü:
--    Vergilendirilen parçaların toplamı ayın matrahına eşit olmalıdır.
--    Dilim tablosunda boşluk ya da çakışma varsa sessizce yanlış vergi
--    üretmek yerine hata verilir (ORA-20013).
--
-- 5. Yuvarlama:
--    BORDRO sütunları NUMBER(12,2) olduğu için sonuç 2 ondalığa yuvarlanır.
--
-- Hata kodları:
--   -20010 Parametre NULL
--   -20011 Kümülatif matrah aylık matrahtan küçük
--   -20012 İlgili yıl için vergi dilimi tanımlı değil
--   -20013 Vergi dilimlerinde boşluk/çakışma var
-- ============================================================================

CREATE OR REPLACE FUNCTION gelir_vergisi_hesapla (
    p_yil               IN NUMBER,
    p_vergi_matrahi     IN NUMBER,
    p_kum_vergi_matrahi IN NUMBER
) RETURN NUMBER IS
    v_onceki_kum     NUMBER;
    v_alt_sinir      NUMBER;
    v_ust_sinir      NUMBER;
    v_dilim_matrah   NUMBER;
    v_kapsanan       NUMBER := 0;
    v_toplam_vergi   NUMBER := 0;
    v_dilim_bulundu  BOOLEAN := FALSE;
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

    -- Bu ay hariç, yıl başından önceki aya kadar biriken kümülatif matrah
    v_onceki_kum := p_kum_vergi_matrahi - p_vergi_matrahi;

    -- (v_onceki_kum, p_kum_vergi_matrahi] aralığıyla kesişen tüm vergi dilimlerini gez.
    -- ust_sinir: yılın en yüksek diliminde NULL (açık uçlu), diğerlerinde dilim_2.
    FOR r IN (
        SELECT dilim_1,
               ust_sinir,
               oran
          FROM (
                SELECT dilim_1,
                       oran,
                       CASE
                           WHEN dilim_1 = MAX(dilim_1) OVER () THEN NULL
                           ELSE dilim_2
                       END AS ust_sinir
                  FROM vergi_dilim
                 WHERE yil = p_yil
               )
         WHERE NVL(ust_sinir, p_kum_vergi_matrahi) > v_onceki_kum
           AND dilim_1 < p_kum_vergi_matrahi
         ORDER BY dilim_1 ASC
    ) LOOP
        v_dilim_bulundu := TRUE;

        -- Kesişim aralığının alt ve üst sınırları
        v_alt_sinir    := GREATEST(v_onceki_kum, r.dilim_1);
        v_ust_sinir    := LEAST(p_kum_vergi_matrahi, NVL(r.ust_sinir, p_kum_vergi_matrahi));
        v_dilim_matrah := v_ust_sinir - v_alt_sinir;

        IF v_dilim_matrah > 0 THEN
            v_toplam_vergi := v_toplam_vergi + (v_dilim_matrah * (r.oran / 100));
            v_kapsanan     := v_kapsanan + v_dilim_matrah;
        END IF;
    END LOOP;

    IF NOT v_dilim_bulundu THEN
        RAISE_APPLICATION_ERROR(
            -20012,
            p_yil || ' yılı ve ' || p_kum_vergi_matrahi ||
            ' kümülatif matrahı için VERGI_DILIM kaydı bulunamadı.'
        );
    END IF;

    IF v_kapsanan <> p_vergi_matrahi THEN
        RAISE_APPLICATION_ERROR(
            -20013,
            p_yil || ' yılı vergi dilimleri (' || v_onceki_kum || ', ' ||
            p_kum_vergi_matrahi || '] aralığını eksiksiz ve çakışmasız kapsamıyor.'
        );
    END IF;

    RETURN ROUND(v_toplam_vergi, 2);
END gelir_vergisi_hesapla;
/

SHOW ERRORS FUNCTION gelir_vergisi_hesapla;

-- Derleme hatası SQL*Plus'ta "WHENEVER SQLERROR" ile yakalanmaz; açıkça kontrol edilir.
BEGIN
    FOR r IN (SELECT object_name FROM user_objects
               WHERE object_name = 'GELIR_VERGISI_HESAPLA' AND status <> 'VALID') LOOP
        RAISE_APPLICATION_ERROR(-20900, r.object_name || ' derlenemedi.');
    END LOOP;
END;
/

-- ============================================================================
-- Hızlı Örnekler (otomatik doğrulama 06_testler.sql içindedir)
-- ============================================================================
SET LINESIZE 140
COLUMN senaryo FORMAT A42
COLUMN hesaplanan_gv FORMAT 9,999,990.00
COLUMN beklenen_gv   FORMAT 9,999,990.00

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
