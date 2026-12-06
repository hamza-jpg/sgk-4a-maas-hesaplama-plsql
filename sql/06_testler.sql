-- ============================================================================
-- 06_testler.sql
-- Otomatik Doğrulama Testleri (01..05 çalıştırıldıktan sonra)
-- ============================================================================
-- Her test [PASS] / [FAIL] olarak yazdırılır. En az bir test başarısızsa
-- blok ORA-20999 ile biter; 00_hepsini_calistir.sql içindeki
-- "WHENEVER SQLERROR EXIT FAILURE" sayesinde SQL*Plus sıfırdan farklı
-- çıkış koduyla kapanır (CI bu sayede kırmızıya döner).
--
-- Bölümler:
--   A. GELIR_VERGISI_HESAPLA: ödev örnekleri, dilim sınırları, açık uçlu
--      son dilim, hata kodları
--   B. 2026 bordroları: satır sayıları, ödev Bölüm 7 değerleri, istisna,
--      tüm satırlarda formül tutarlılığı, Ekim 2026 rapor sırası,
--      Türkçe karakterlerin bozulmadan kaydedilmesi
--   C. MAAS_HESAPLA hata yolları: mükerrer dönem, geçersiz parametre,
--      sıra dışı ay, yarım kalan dönemin geri alınması
--
-- Testler 2026 verisini değiştirmez; geçici olarak kullanılan 2025 bordroları
-- ve 2099 vergi dilimleri test sonunda temizlenir.
-- ============================================================================

SET SERVEROUTPUT ON SIZE UNLIMITED FORMAT WRAPPED
SET FEEDBACK OFF
SET LINESIZE 200

PROMPT
PROMPT === OTOMATIK TESTLER ===

DECLARE
    g_toplam  PLS_INTEGER := 0;
    g_hatali  PLS_INTEGER := 0;
    v_n       NUMBER;
    v_kod     NUMBER;
    v_metin   VARCHAR2(4000);
    r         bordro%ROWTYPE;

    -- ---------------------------------------------------------------- yardımcılar
    PROCEDURE kontrol (p_ad IN VARCHAR2, p_sonuc IN BOOLEAN, p_detay IN VARCHAR2 DEFAULT NULL) IS
    BEGIN
        g_toplam := g_toplam + 1;
        IF p_sonuc THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] ' || p_ad);
        ELSE
            g_hatali := g_hatali + 1;
            DBMS_OUTPUT.PUT_LINE('[FAIL] ' || p_ad || ' -> ' || p_detay);
        END IF;
    END kontrol;

    PROCEDURE esit (p_ad IN VARCHAR2, p_gercek IN NUMBER, p_beklenen IN NUMBER) IS
    BEGIN
        kontrol(p_ad,
                p_gercek IS NOT NULL AND p_gercek = p_beklenen,
                'gercek=' || NVL(TO_CHAR(p_gercek), 'NULL') || ', beklenen=' || p_beklenen);
    END esit;

    PROCEDURE hata_kodu (p_ad IN VARCHAR2, p_gercek IN NUMBER, p_beklenen IN NUMBER) IS
    BEGIN
        kontrol(p_ad,
                p_gercek = p_beklenen,
                'beklenen ORA' || p_beklenen || ', alinan ' ||
                CASE WHEN p_gercek = 0 THEN 'hata yok' ELSE 'ORA' || p_gercek END);
    END hata_kodu;

    -- Fonksiyonu çağırır; hata olursa SQLCODE, olmazsa 0 döner
    FUNCTION gv_hata (p_yil IN NUMBER, p_matrah IN NUMBER, p_kum IN NUMBER) RETURN NUMBER IS
    BEGIN
        v_n := gelir_vergisi_hesapla(p_yil, p_matrah, p_kum);
        RETURN 0;
    EXCEPTION
        WHEN OTHERS THEN RETURN SQLCODE;
    END gv_hata;

    -- Prosedürü çağırır; hata olursa SQLCODE, olmazsa 0 döner
    FUNCTION maas_hata (p_yil IN NUMBER, p_ay IN NUMBER) RETURN NUMBER IS
    BEGIN
        maas_hesapla(p_yil, p_ay);
        RETURN 0;
    EXCEPTION
        WHEN OTHERS THEN RETURN SQLCODE;
    END maas_hata;

    FUNCTION bordro_satiri (p_sicil IN VARCHAR2, p_yil IN NUMBER, p_ay IN NUMBER) RETURN bordro%ROWTYPE IS
        v_satir bordro%ROWTYPE;
    BEGIN
        SELECT b.*
          INTO v_satir
          FROM bordro b
          JOIN personel p
            ON p.personel_id = b.personel_id
         WHERE p.sicil_no = p_sicil
           AND b.yil = p_yil
           AND b.ay  = p_ay;
        RETURN v_satir;
    END bordro_satiri;

    FUNCTION donem_satir_sayisi (p_yil IN NUMBER, p_ay IN NUMBER DEFAULT NULL) RETURN NUMBER IS
        v_sayi NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_sayi FROM bordro
         WHERE yil = p_yil AND (p_ay IS NULL OR ay = p_ay);
        RETURN v_sayi;
    END donem_satir_sayisi;
BEGIN
    -- ======================================================================
    -- A. GELIR_VERGISI_HESAPLA
    -- ======================================================================
    DBMS_OUTPUT.PUT_LINE('--- A. GELIR_VERGISI_HESAPLA');
    esit('A01 Odev ornegi: 34.000 matrah, kum 204.000 (parcali %15/%20)',
         gelir_vergisi_hesapla(2026, 34000, 204000), 5800);
    esit('A02 Alt dilim: 44.625 matrah, kum 180.000 (%15)',
         gelir_vergisi_hesapla(2026, 44625, 180000), 6693.75);
    esit('A03 Tam sinir: kum 190.000 alt dilimde kalir',
         gelir_vergisi_hesapla(2026, 44625, 190000), 6693.75);
    esit('A04 Dilim asimi: kum 200.000 (parcali)',
         gelir_vergisi_hesapla(2026, 44625, 200000), 7193.75);
    esit('A05 Tamamen %20 dilimi: kum 240.000',
         gelir_vergisi_hesapla(2026, 44625, 240000), 8925);
    esit('A06 2025 dilimleri: 38.250 matrah, kum 191.250 (158.000 siniri)',
         gelir_vergisi_hesapla(2025, 38250, 191250), 7400);
    esit('A07 Tek ayda uc dilim: 300.000 matrah, kum 450.000 (%15+%20+%27)',
         gelir_vergisi_hesapla(2026, 300000, 450000), 61500);
    esit('A08 Son dilim acik uclu: 1.000.000 matrah, kum 10.500.000 (%40)',
         gelir_vergisi_hesapla(2026, 1000000, 10500000), 400000);
    esit('A09 Sifir matrah -> 0',
         gelir_vergisi_hesapla(2026, 0, 0), 0);
    hata_kodu('A10 NULL parametre -> ORA-20010',
              gv_hata(2026, NULL, 1000), -20010);
    hata_kodu('A11 Kumulatif < aylik matrah -> ORA-20011',
              gv_hata(2026, 5000, 1000), -20011);
    hata_kodu('A12 Dilimi tanimsiz yil (2027) -> ORA-20012',
              gv_hata(2027, 1000, 1000), -20012);

    -- Bosluklu dilim tablosu: 0-100 ve 200+ tanimli, 100-200 araligi eksik
    INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2099,   0, 100, 15);
    INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2099, 200, 300, 20);
    hata_kodu('A13 Dilimlerde bosluk -> ORA-20013',
              gv_hata(2099, 150, 150), -20013);
    ROLLBACK;

    -- ======================================================================
    -- B. 2026 BORDROLARI (05_calistir_ve_raporla.sql sonrası)
    -- ======================================================================
    DBMS_OUTPUT.PUT_LINE('--- B. 2026 bordrolari');
    esit('B01 2026 toplam bordro satiri = 12 ay x 20 personel',
         donem_satir_sayisi(2026), 240);

    SELECT COUNT(*) INTO v_n
      FROM (SELECT ay FROM bordro WHERE yil = 2026 GROUP BY ay HAVING COUNT(*) = 20);
    esit('B02 Her ay icin 20 personelin bordrosu var', v_n, 12);

    -- Ödev Bölüm 7: her ay aynı olan değerler (Ahmet Yılmaz, 52.500 TL)
    r := bordro_satiri('000101', 2026, 1);
    esit('B03 000101 ssk_isci',         r.ssk_isci,         7350);
    esit('B04 000101 issizlik_isci',    r.issizlik_isci,    525);
    esit('B05 000101 ssk_isveren',      r.ssk_isveren,      11418.75);
    esit('B06 000101 issizlik_isveren', r.issizlik_isveren, 1050);
    esit('B07 000101 vergi_matrah',     r.vergi_matrah,     44625);
    esit('B08 000101 damga_vergisi',    r.damga_vergisi,    398.48);
    esit('B09 000101 toplam_maliyet',   r.toplam_maliyet,   64968.75);
    esit('B10 000101 Ocak net ucret',   r.net_ucret,        41743.77);

    r := bordro_satiri('000101', 2026, 5);
    esit('B11 000101 Mayis GV (190.000 gecisi parcali)', r.aylik_gelir_vergisi, 8350);
    esit('B12 000101 Mayis net ucret',                    r.net_ucret,           40087.52);
    r := bordro_satiri('000101', 2026, 9);
    esit('B13 000101 Eylul GV (400.000 gecisi parcali)',  r.aylik_gelir_vergisi, 9038.75);
    r := bordro_satiri('000101', 2026, 10);
    esit('B14 000101 Ekim GV (%27)',                      r.aylik_gelir_vergisi, 12048.75);
    esit('B15 000101 Ekim net ucret',                     r.net_ucret,           36388.77);
    r := bordro_satiri('000101', 2026, 12);
    esit('B16 000101 Aralik kumulatif matrah',            r.kumulatif_vergi_matrahi, 535500);

    -- İstisna: aylık GV istisnanın altında -> ödenecek GV 0, net negatif vergi almaz
    r := bordro_satiri('000119', 2026, 1);
    esit('B17 000119 (30.000 TL) aylik GV < istisna', r.aylik_gelir_vergisi, 3825);
    esit('B18 000119 net ucret (odenecek GV = 0)',    r.net_ucret,           25272.30);

    -- Tüm satırlarda tutarlılık (240 satırın hepsi)
    SELECT COUNT(*) INTO v_n
      FROM (SELECT kumulatif_vergi_matrahi,
                   SUM(vergi_matrah) OVER (PARTITION BY personel_id, yil ORDER BY ay) AS beklenen
              FROM bordro WHERE yil = 2026)
     WHERE kumulatif_vergi_matrahi <> beklenen;
    esit('B19 Tum satirlarda kumulatif matrah = onceki aylar + bu ay', v_n, 0);

    SELECT COUNT(*) INTO v_n FROM bordro
     WHERE yil = 2026
       AND aylik_gelir_vergisi <> gelir_vergisi_hesapla(yil, vergi_matrah, kumulatif_vergi_matrahi);
    esit('B20 Tum satirlarda aylik GV = fonksiyon sonucu', v_n, 0);

    SELECT COUNT(*) INTO v_n FROM bordro
     WHERE yil = 2026
       AND (   net_ucret <> brut_maas - ssk_isci - issizlik_isci - damga_vergisi
                            - GREATEST(aylik_gelir_vergisi - gelir_vergisi_istisna, 0)
            OR toplam_maliyet <> brut_maas + ssk_isveren + issizlik_isveren
            OR vergi_matrah <> brut_maas - ssk_isci - issizlik_isci);
    esit('B21 Tum satirlarda matrah, net ucret ve maliyet formulleri tutarli', v_n, 0);

    -- Ekim 2026 rapor sorgusu (05 ile aynı sıralama)
    SELECT LISTAGG(sicil_no, ',') WITHIN GROUP (ORDER BY sira)
      INTO v_metin
      FROM (SELECT p.sicil_no,
                   ROW_NUMBER() OVER (ORDER BY b.net_ucret DESC, b.brut_maas DESC, p.sicil_no) AS sira
              FROM bordro b
              JOIN personel p ON p.personel_id = b.personel_id
             WHERE b.yil = 2026 AND b.ay = 10)
     WHERE sira <= 3;
    kontrol('B22 Ekim 2026 ilk 3: 000120, 000106, 000116',
            v_metin = '000120,000106,000116', 'gercek=' || v_metin);

    -- Türkçe karakterler doğru kaydedilmiş mi? (istemci kodlamasından bağımsız UNISTR ile)
    SELECT COUNT(*) INTO v_n
      FROM personel
     WHERE (sicil_no = '000120' AND ad || ' ' || soyad = UNISTR('B\00FC\015Fra Erdo\011Fan'))
        OR (sicil_no = '000111' AND ad || ' ' || soyad = UNISTR('Can \00D6zt\00FCrk'))
        OR (sicil_no = '000119' AND ad || ' ' || soyad = UNISTR('Tar\0131k Bulut'));
    esit('B23 Turkce karakterli adlar bozulmadan kaydedildi', v_n, 3);

    -- ======================================================================
    -- C. MAAS_HESAPLA HATA YOLLARI
    -- ======================================================================
    DBMS_OUTPUT.PUT_LINE('--- C. MAAS_HESAPLA hata yollari');
    hata_kodu('C01 Ayni donem ikinci kez -> ORA-20003', maas_hata(2026, 1), -20003);
    esit('C02 Mukerrer denemeden sonra 2026 satir sayisi degismedi', donem_satir_sayisi(2026), 240);
    hata_kodu('C03 Ay = 13 -> ORA-20002',            maas_hata(2026, 13),   -20002);
    hata_kodu('C04 Ay = NULL -> ORA-20002',          maas_hata(2026, NULL), -20002);
    hata_kodu('C05 Yil = 1999 -> ORA-20001',         maas_hata(1999, 1),    -20001);
    hata_kodu('C06 Sozlesmesi olmayan yil -> ORA-20004', maas_hata(2024, 1), -20004);

    -- Sıra dışı çalıştırma: 2025 Ocak-Nisan yokken Mayıs hesaplanamaz
    hata_kodu('C07 Onceki aylar yokken Mayis -> ORA-20005', maas_hata(2025, 5), -20005);
    esit('C08 Basarisiz denemeden sonra 2025 icin satir yazilmadi', donem_satir_sayisi(2025), 0);

    -- Yarım kalan dönem: 2025 Ocak hesaplanır, bir personelin Ocak satırı silinir.
    -- Şubat hesaplanırken 19 personel yazıldıktan sonra son personelde hata alınır;
    -- dönem tamamen geri alınmalı ve çağıranın commit edilmemiş işi korunmalı.
    esit('C09 2025 Ocak hesaplandi', maas_hata(2025, 1), 0);
    DELETE FROM bordro
     WHERE yil = 2025 AND ay = 1
       AND personel_id = (SELECT personel_id FROM personel WHERE sicil_no = '000121');
    COMMIT;
    INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran) VALUES (2099, 0, 100, 15);  -- çağıranın işi
    hata_kodu('C10 Eksik Ocak ile Subat -> ORA-20005', maas_hata(2025, 2), -20005);
    esit('C11 Subat donemi tamamen geri alindi (0 satir)', donem_satir_sayisi(2025, 2), 0);
    SELECT COUNT(*) INTO v_n FROM vergi_dilim WHERE yil = 2099;
    esit('C12 Cagiranin commit edilmemis isi korundu', v_n, 1);

    -- Temizlik
    ROLLBACK;
    DELETE FROM bordro WHERE yil = 2025;
    COMMIT;

    -- ======================================================================
    -- SONUÇ
    -- ======================================================================
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('TEST SONUCU: ' || (g_toplam - g_hatali) || '/' || g_toplam || ' basarili');
    IF g_hatali > 0 THEN
        RAISE_APPLICATION_ERROR(-20999, g_hatali || ' test basarisiz.');
    END IF;
END;
/

SET FEEDBACK ON
