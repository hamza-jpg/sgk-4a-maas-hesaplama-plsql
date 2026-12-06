-- ============================================================================
-- 05_calistir_ve_raporla.sql
-- Ocak-Aralık 2026 Bordrolarının Hesaplanması, Doğrulama ve Ekim 2026 Raporu
-- ============================================================================

SET SERVEROUTPUT ON
SET LINESIZE 180
SET PAGESIZE 50

-- Tekrar çalıştırıldığında temiz hesaplama yapmak için 2026 bordrolarını temizle
DELETE FROM bordro WHERE yil = 2026;
COMMIT;

-- ============================================================================
-- 1. Ocak-Aralık 2026 (12 Ay) Sırayla Bordro Hesaplama
-- ============================================================================
BEGIN
    FOR v_ay IN 1..12 LOOP
        maas_hesapla(p_yil => 2026, p_ay => v_ay);
    END LOOP;
END;
/

-- ============================================================================
-- 2. Mükerrer Bordro Koruma Testi (Aynı ay tekrar çağrılınca hata vermeli)
-- ============================================================================
BEGIN
    maas_hesapla(p_yil => 2026, p_ay => 1);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Mukerrer koruma testi BASARILI -> ' || SQLERRM);
END;
/

-- ============================================================================
-- 3. Doğrulama 1: Her Ay İçin Personel Kayıt Sayısı (12 ay x 20 personel = 240)
-- ============================================================================
PROMPT
PROMPT === DOGRULAMA 1: 2026 AYLIK BORDRO KAYIT SAYILARI ===
SELECT yil,
       COUNT(DISTINCT ay) AS ay_sayisi,
       COUNT(*)           AS toplam_bordro_satiri
  FROM bordro
 WHERE yil = 2026
 GROUP BY yil;

-- ============================================================================
-- 4. Doğrulama 2: PDF Bölüm 7 Örneği (Ahmet Yılmaz, Brüt 52.500 TL, 12 Ay)
--    Beklenen sabit değerler:
--    ssk_isci=7350.00 | issizlik_isci=525.00 | ssk_isveren=11418.75
--    issizlik_isveren=1050.00 | vergi_matrah=44625.00 | damga=398.48
--    toplam_maliyet=64968.75
-- ============================================================================
PROMPT
PROMPT === DOGRULAMA 2: AHMET YILMAZ (52.500 TL BRUT) 2026 12 AYLIK DOKUM ===
COLUMN ay                    FORMAT 99
COLUMN brut_maas             FORMAT 999,990.00
COLUMN ssk_isci              FORMAT 99,990.00
COLUMN issizlik_isci         FORMAT 9,990.00
COLUMN vergi_matrah          FORMAT 99,990.00
COLUMN kumulatif_vergi_matrahi FORMAT 999,990.00 HEADING 'KUMULATIF_MATRAH'
COLUMN aylik_gelir_vergisi   FORMAT 99,990.00  HEADING 'AYLIK_GV'
COLUMN damga_vergisi         FORMAT 9,990.00   HEADING 'DAMGA_V'
COLUMN net_ucret             FORMAT 999,990.00
COLUMN toplam_maliyet        FORMAT 999,990.00

SELECT ay,
       brut_maas,
       ssk_isci,
       issizlik_isci,
       vergi_matrah,
       kumulatif_vergi_matrahi,
       aylik_gelir_vergisi,
       damga_vergisi,
       net_ucret,
       toplam_maliyet
  FROM bordro
 WHERE personel_id = 1
   AND yil = 2026
 ORDER BY ay;

-- ============================================================================
-- 5. Doğrulama 3: İstisna Alt Sınırı Testi (Tarık Bulut, ID 18, Brüt 30.000 TL)
--    Aylık GV (3.825 TL) < İstisna (4.211 TL) -> Ödenecek GV = 0 olmalı!
-- ============================================================================
PROMPT
PROMPT === DOGRULAMA 3: ISTISNA KORUMA TESTI (30.000 TL BRUT, OCAK-MART 2026) ===
SELECT ay,
       brut_maas,
       vergi_matrah,
       aylik_gelir_vergisi,
       gelir_vergisi_istisna,
       GREATEST(aylik_gelir_vergisi - gelir_vergisi_istisna, 0) AS odenecek_gv,
       net_ucret
  FROM bordro
 WHERE personel_id = 18
   AND yil = 2026
   AND ay <= 3
 ORDER BY ay;

-- ============================================================================
-- 6. ÖDEV RAPOR SORGUSU: Ekim 2026'da En Yüksek Maaş Alan İlk 3 Personel
-- ============================================================================
PROMPT
PROMPT === RAPOR SORGUSU: EKIM 2026 EN YUKSEK MAASLI ILK 3 PERSONEL ===
COLUMN sicil_no   FORMAT A10
COLUMN ad_soyad   FORMAT A22
COLUMN departman  FORMAT A12

SELECT p.sicil_no,
       p.ad || ' ' || p.soyad AS ad_soyad,
       s.departman,
       b.brut_maas,
       b.aylik_gelir_vergisi,
       b.net_ucret,
       b.toplam_maliyet
  FROM bordro b
  JOIN personel p
    ON p.personel_id = b.personel_id
  JOIN sozlesme s
    ON s.personel_id = b.personel_id
   AND s.yil = b.yil
 WHERE b.yil = 2026
   AND b.ay = 10
 ORDER BY b.net_ucret DESC, b.brut_maas DESC
 FETCH FIRST 3 ROWS ONLY;
