-- ============================================================================
-- 04_maas_hesapla.sql
-- MAAS_HESAPLA Prosedürü — SGK 4-A Aylık Personel Bordro Hesaplama
-- ============================================================================
-- Ödev Kuralları ve Formüller:
--   1. ssk_isci         = ROUND(brut_maas * 0.14, 2)
--   2. issizlik_isci    = ROUND(brut_maas * 0.01, 2)
--   3. ssk_isveren      = ROUND(brut_maas * 0.2175, 2)
--   4. issizlik_isveren = ROUND(brut_maas * 0.02, 2)
--   5. damga_vergisi    = ROUND(brut_maas * 0.00759, 2)
--   6. vergi_matrah     = ROUND(brut_maas - ssk_isci - issizlik_isci, 2)
--   7. kumulatif_matrah = onceki_aylar_toplami (ay < p_AY) + vergi_matrah
--   8. aylik_gv         = GELIR_VERGISI_HESAPLA(p_YIL, vergi_matrah, kumulatif)
--   9. gelir_vergisi_istisna = 4211.00 TL (sabit)
--  10. odenecek_gv      = GREATEST(aylik_gv - 4211, 0)  -- Negatife düşmez!
--  11. net_ucret        = ROUND(brut - ssk_isci - issizlik_isci - odenecek_gv - damga, 2)
--  12. toplam_maliyet   = ROUND(brut + ssk_isveren + issizlik_isveren, 2)
--
-- Güvenlik Kuralları:
--   * Sıralı ay kontrolü: Kümülatif matrah önceki ayların bordrolarından
--     toplandığı için bir personelin Ocak..(p_AY-1) bordrolarından biri
--     eksikse vergi sessizce yanlış çıkar. Bu durumda hesaplama yapılmaz
--     (ORA-20005); aylar Ocak'tan Aralık'a doğru sırayla çalıştırılmalıdır.
--   * Mükerrer kontrol: Dönem daha önce hesaplanmışsa hiçbir satır
--     yazılmaz (ORA-20003). Yeniden hesaplamak için önce o dönemin
--     BORDRO kayıtları silinmelidir.
--   * İşlem bütünlüğü: Dönem ya tamamen yazılır ya da hiç yazılmaz.
--     Hata durumunda yalnızca bu prosedürün başında alınan SAVEPOINT'e
--     dönülür; çağıranın daha önce yaptığı işler geri alınmaz.
--     Başarılı hesaplamanın sonunda COMMIT yapılır (toplu bordro işi).
--
-- Hata kodları:
--   -20001 Geçersiz yıl          -20002 Geçersiz ay
--   -20003 Dönem zaten hesaplanmış (mükerrer)
--   -20004 O yıl için sözleşme yok
--   -20005 Önceki ayların bordrosu eksik (sıra dışı çalıştırma)
-- ============================================================================

CREATE OR REPLACE PROCEDURE maas_hesapla (
    p_yil IN NUMBER,
    p_ay  IN NUMBER
) IS
    -- Ödevde verilen sabit oranlar ve istisna tutarı
    c_ssk_isci_oran       CONSTANT NUMBER := 0.14;
    c_issizlik_isci_oran  CONSTANT NUMBER := 0.01;
    c_ssk_isveren_oran    CONSTANT NUMBER := 0.2175;
    c_issizlik_isv_oran   CONSTANT NUMBER := 0.02;
    c_damga_oran          CONSTANT NUMBER := 0.00759;
    c_gv_istisna          CONSTANT NUMBER := 4211.00;

    -- Hesaplama değişkenleri (%TYPE ile BORDRO sütun tiplerine bağlı)
    v_ssk_isci            bordro.ssk_isci%TYPE;
    v_issizlik_isci       bordro.issizlik_isci%TYPE;
    v_ssk_isveren         bordro.ssk_isveren%TYPE;
    v_issizlik_isveren    bordro.issizlik_isveren%TYPE;
    v_damga_vergisi       bordro.damga_vergisi%TYPE;
    v_vergi_matrah        bordro.vergi_matrah%TYPE;
    v_onceki_kum_matrah   bordro.kumulatif_vergi_matrahi%TYPE;
    v_kumulatif_matrah    bordro.kumulatif_vergi_matrahi%TYPE;
    v_aylik_gv            bordro.aylik_gelir_vergisi%TYPE;
    v_odenecek_gv         NUMBER(12,2);
    v_net_ucret           bordro.net_ucret%TYPE;
    v_toplam_maliyet      bordro.toplam_maliyet%TYPE;
    v_onceki_ay_sayisi    PLS_INTEGER;
    v_donem_kayit_sayisi  PLS_INTEGER;
    v_kayit_sayisi        PLS_INTEGER := 0;
BEGIN
    -- Hata halinde yalnızca bu noktaya dönülür (çağıranın işi korunur).
    -- İlk komut olmalı: istisna bölümündeki ROLLBACK TO her durumda geçerli olsun.
    SAVEPOINT sp_maas_hesapla;

    -- 1. Girdi parametre doğrulaması
    IF p_yil IS NULL OR p_yil NOT BETWEEN 2000 AND 2100 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Geçersiz yıl değeri: ' || NVL(TO_CHAR(p_yil), 'NULL'));
    END IF;

    IF p_ay IS NULL OR p_ay NOT BETWEEN 1 AND 12 OR p_ay <> TRUNC(p_ay) THEN
        RAISE_APPLICATION_ERROR(-20002, 'Geçersiz ay değeri (1-12 olmalı): ' || NVL(TO_CHAR(p_ay), 'NULL'));
    END IF;

    -- 2. Mükerrer dönem kontrolü (hiçbir satır yazılmadan önce)
    SELECT COUNT(*)
      INTO v_donem_kayit_sayisi
      FROM bordro
     WHERE yil = p_yil
       AND ay  = p_ay;

    IF v_donem_kayit_sayisi > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20003,
            p_yil || '/' || LPAD(p_ay, 2, '0') ||
            ' dönemi için bordro kayıtları zaten mevcut (mükerrer kayıt engellendi).'
        );
    END IF;

    -- 3. İlgili yılda sözleşmesi bulunan her personel için Cursor FOR LOOP
    FOR r IN (
        SELECT s.personel_id,
               p.sicil_no,
               s.brut_maas
          FROM sozlesme s
          JOIN personel p
            ON p.personel_id = s.personel_id
         WHERE s.yil = p_yil
         ORDER BY s.personel_id
    ) LOOP
        -- Sabit oranlı kesintiler ve işveren payları (2 ondalığa yuvarlı)
        v_ssk_isci         := ROUND(r.brut_maas * c_ssk_isci_oran, 2);
        v_issizlik_isci    := ROUND(r.brut_maas * c_issizlik_isci_oran, 2);
        v_ssk_isveren      := ROUND(r.brut_maas * c_ssk_isveren_oran, 2);
        v_issizlik_isveren := ROUND(r.brut_maas * c_issizlik_isv_oran, 2);
        v_damga_vergisi    := ROUND(r.brut_maas * c_damga_oran, 2);

        -- Aylık gelir vergisi matrahı
        v_vergi_matrah     := ROUND(r.brut_maas - v_ssk_isci - v_issizlik_isci, 2);

        -- Aynı yılın önceki aylarındaki bordro sayısı ve matrah toplamı (Ocak'ta 0 / 0)
        SELECT COUNT(*),
               NVL(SUM(vergi_matrah), 0)
          INTO v_onceki_ay_sayisi,
               v_onceki_kum_matrah
          FROM bordro
         WHERE personel_id = r.personel_id
           AND yil = p_yil
           AND ay < p_ay;

        -- Sıralı ay kontrolü: Ocak..(p_AY-1) bordrolarının tamamı mevcut olmalı
        IF v_onceki_ay_sayisi <> p_ay - 1 THEN
            RAISE_APPLICATION_ERROR(
                -20005,
                'Sicil ' || r.sicil_no || ' için ' || p_yil || ' yılında önceki ' ||
                (p_ay - 1) || ' aydan yalnızca ' || v_onceki_ay_sayisi ||
                ' tanesinin bordrosu var. Aylar Ocak''tan itibaren sırayla hesaplanmalıdır.'
            );
        END IF;

        -- Bu ay dahil kümülatif vergi matrahı
        v_kumulatif_matrah := ROUND(v_onceki_kum_matrah + v_vergi_matrah, 2);

        -- Parçalı vergi dilimi fonksiyonu çağrısı
        v_aylik_gv := gelir_vergisi_hesapla(
            p_yil               => p_yil,
            p_vergi_matrahi     => v_vergi_matrah,
            p_kum_vergi_matrahi => v_kumulatif_matrah
        );

        -- İstisna mantığı: Ödenecek gelir vergisi 0'ın altına düşemez
        v_odenecek_gv := GREATEST(ROUND(v_aylik_gv - c_gv_istisna, 2), 0);

        -- Çalışanın eline geçen net ücret ve işverene toplam maliyet
        v_net_ucret := ROUND(
            r.brut_maas - v_ssk_isci - v_issizlik_isci - v_odenecek_gv - v_damga_vergisi,
            2
        );
        v_toplam_maliyet := ROUND(
            r.brut_maas + v_ssk_isveren + v_issizlik_isveren,
            2
        );

        -- Hesaplanan ayın bordro satırını ekle
        INSERT INTO bordro (
            personel_id,
            yil,
            ay,
            brut_maas,
            ssk_isci,
            ssk_isveren,
            issizlik_isci,
            issizlik_isveren,
            vergi_matrah,
            aylik_gelir_vergisi,
            kumulatif_vergi_matrahi,
            damga_vergisi,
            gelir_vergisi_istisna,
            net_ucret,
            toplam_maliyet
        ) VALUES (
            r.personel_id,
            p_yil,
            p_ay,
            r.brut_maas,
            v_ssk_isci,
            v_ssk_isveren,
            v_issizlik_isci,
            v_issizlik_isveren,
            v_vergi_matrah,
            v_aylik_gv,
            v_kumulatif_matrah,
            v_damga_vergisi,
            c_gv_istisna,
            v_net_ucret,
            v_toplam_maliyet
        );

        v_kayit_sayisi := v_kayit_sayisi + 1;
    END LOOP;

    IF v_kayit_sayisi = 0 THEN
        RAISE_APPLICATION_ERROR(-20004, p_yil || ' yılı için sözleşmesi bulunan personel yok.');
    END IF;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE(
        p_yil || '/' || LPAD(p_ay, 2, '0') || ' dönemi tamamlandı: ' ||
        v_kayit_sayisi || ' personel bordrosu oluşturuldu.'
    );

EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        -- Eşzamanlı çalıştırma gibi ön kontrolü atlatan durumlar için ikinci savunma hattı
        ROLLBACK TO sp_maas_hesapla;
        RAISE_APPLICATION_ERROR(
            -20003,
            p_yil || '/' || LPAD(p_ay, 2, '0') ||
            ' dönemi için bordro kayıtları zaten mevcut (mükerrer kayıt engellendi).'
        );
    WHEN OTHERS THEN
        -- Bu dönem için yazılan satırları geri al, hatayı olduğu gibi ilet
        ROLLBACK TO sp_maas_hesapla;
        RAISE;
END maas_hesapla;
/

SHOW ERRORS PROCEDURE maas_hesapla;

-- Derleme hatası SQL*Plus'ta "WHENEVER SQLERROR" ile yakalanmaz; açıkça kontrol edilir.
BEGIN
    FOR r IN (SELECT object_name FROM user_objects
               WHERE object_name = 'MAAS_HESAPLA' AND status <> 'VALID') LOOP
        RAISE_APPLICATION_ERROR(-20900, r.object_name || ' derlenemedi.');
    END LOOP;
END;
/
