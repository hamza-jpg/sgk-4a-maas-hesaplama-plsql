-- ============================================================================
-- 05_calistir_ve_raporla.sql
-- Ocak-Aralık 2026 Bordrolarının Hesaplanması, Örnek Dökümler ve Ekim 2026 Raporu
-- (Otomatik doğrulamalar 06_testler.sql içindedir.)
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
-- 2. 2026 Aylık Bordro Kayıt Sayıları (12 ay x 20 personel = 240)
-- ============================================================================
PROMPT
PROMPT === 2026 AYLIK BORDRO KAYIT SAYILARI ===
SELECT yil,
       COUNT(DISTINCT ay) AS ay_sayisi,
       COUNT(*)           AS toplam_bordro_satiri
  FROM bordro
 WHERE yil = 2026
 GROUP BY yil;

-- ============================================================================
-- 3. Ödev Bölüm 7 Örneği (Ahmet Yılmaz, sicil 000101, Brüt 52.500 TL, 12 Ay)
--    Beklenen sabit değerler:
--    ssk_isci=7350.00 | issizlik_isci=525.00 | ssk_isveren=11418.75
--    issizlik_isveren=1050.00 | vergi_matrah=44625.00 | damga=398.48
--    toplam_maliyet=64968.75
-- ============================================================================
PROMPT
PROMPT === AHMET YILMAZ (52.500 TL BRUT) 2026 12 AYLIK DOKUM ===
COLUMN ay                      FORMAT 99
COLUMN brut_maas               FORMAT 999,990.00
COLUMN ssk_isci                FORMAT 99,990.00
COLUMN issizlik_isci           FORMAT 9,990.00
COLUMN vergi_matrah            FORMAT 999,990.00
COLUMN kumulatif_vergi_matrahi FORMAT 9,999,990.00 HEADING 'KUMULATIF_MATRAH'
COLUMN aylik_gelir_vergisi     FORMAT 99,990.00    HEADING 'AYLIK_GV'
COLUMN odenecek_gv             FORMAT 99,990.00    HEADING 'ODENECEK_GV'
COLUMN damga_vergisi           FORMAT 9,990.00     HEADING 'DAMGA_V'
COLUMN gelir_vergisi_istisna   FORMAT 9,990.00     HEADING 'ISTISNA'
COLUMN net_ucret               FORMAT 999,990.00
COLUMN toplam_maliyet          FORMAT 999,990.00

SELECT b.ay,
       b.brut_maas,
       b.ssk_isci,
       b.issizlik_isci,
       b.vergi_matrah,
       b.kumulatif_vergi_matrahi,
       b.aylik_gelir_vergisi,
       GREATEST(b.aylik_gelir_vergisi - b.gelir_vergisi_istisna, 0) AS odenecek_gv,
       b.damga_vergisi,
       b.net_ucret,
       b.toplam_maliyet
  FROM bordro b
  JOIN personel p
    ON p.personel_id = b.personel_id
 WHERE p.sicil_no = '000101'
   AND b.yil = 2026
 ORDER BY b.ay;

-- ============================================================================
-- 4. İstisna Alt Sınırı Örneği (Tarık Bulut, sicil 000119, Brüt 30.000 TL)
--    Aylık GV (3.825 TL) < İstisna (4.211 TL) -> Ödenecek GV = 0 olmalı!
-- ============================================================================
PROMPT
PROMPT === ISTISNA ORNEGI (30.000 TL BRUT, OCAK-MART 2026) ===
SELECT b.ay,
       b.brut_maas,
       b.vergi_matrah,
       b.aylik_gelir_vergisi,
       b.gelir_vergisi_istisna,
       GREATEST(b.aylik_gelir_vergisi - b.gelir_vergisi_istisna, 0) AS odenecek_gv,
       b.net_ucret
  FROM bordro b
  JOIN personel p
    ON p.personel_id = b.personel_id
 WHERE p.sicil_no = '000119'
   AND b.yil = 2026
   AND b.ay <= 3
 ORDER BY b.ay;

-- ============================================================================
-- 5. ÖDEV RAPOR SORGUSU: Ekim 2026'da En Yüksek Maaş Alan İlk 3 Personel
--    "Maaş" = net ücret (çalışanın eline geçen tutar). Net eşitse brüt maaşa,
--    o da eşitse sicil numarasına göre sıralanır; böylece sonuç her
--    çalıştırmada aynıdır.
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
       GREATEST(b.aylik_gelir_vergisi - b.gelir_vergisi_istisna, 0) AS odenecek_gv,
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
 ORDER BY b.net_ucret DESC, b.brut_maas DESC, p.sicil_no
 FETCH FIRST 3 ROWS ONLY;
