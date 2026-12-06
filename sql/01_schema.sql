-- ============================================================================
-- 01_schema.sql
-- SGK 4-A Personel Maaş Hesaplama Sistemi — Oracle Veritabanı Şeması
-- ============================================================================
-- Not: Ödevle gelen ham SQL dosyalarındaki PostgreSQL sözdizimleri
-- (BIGINT, ~ regex operatörü, CHECK içinde CURRENT_DATE) Oracle PL/SQL
-- standartlarına (NUMBER, VARCHAR2, REGEXP_LIKE) uyarlanmıştır.
-- ============================================================================

-- Script tekrar çalıştırıldığında temiz kurulum için mevcut tabloları
-- Foreign Key sırasına göre güvenli biçimde kaldırır.
BEGIN
    FOR t IN (
        SELECT table_name
          FROM user_tables
         WHERE table_name IN ('BORDRO', 'SOZLESME', 'VERGI_DILIM', 'PERSONEL')
         ORDER BY CASE table_name
                    WHEN 'BORDRO'      THEN 1
                    WHEN 'SOZLESME'    THEN 2
                    WHEN 'VERGI_DILIM' THEN 3
                    WHEN 'PERSONEL'    THEN 4
                  END
    ) LOOP
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS PURGE';
    END LOOP;
END;
/

-- 1. PERSONEL Tablosu: Çalışanların kimlik ve iletişim bilgileri
CREATE TABLE personel (
    personel_id   NUMBER(19) GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sicil_no      VARCHAR2(20) NOT NULL UNIQUE,
    ad            VARCHAR2(50) NOT NULL,
    soyad         VARCHAR2(50) NOT NULL,
    -- Oracle CHECK kısıtlarında SYSDATE/CURRENT_DATE kullanılamaz (ORA-02436).
    -- Makul alt sınır sabit tarih literali ile kontrol edilir.
    dogum_tarihi  DATE NOT NULL CHECK (dogum_tarihi >= DATE '1900-01-01'),
    -- TC kimlik no: 0 ile başlamayan 11 rakam (Oracle REGEXP_LIKE)
    tc_no         CHAR(11) NOT NULL UNIQUE CHECK (REGEXP_LIKE(tc_no, '^[1-9][0-9]{10}$')),
    -- Uluslararası telefon formatı: +905XXXXXXXXX vb.
    telefon_no    VARCHAR2(16) NOT NULL CHECK (REGEXP_LIKE(telefon_no, '^\+[1-9][0-9]{7,14}$'))
);

-- 2. SOZLESME Tablosu: Personelin yıllık brüt maaş ve departman bilgisi
CREATE TABLE sozlesme (
    sozlesme_id   NUMBER(19) GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    personel_id   NUMBER(19) NOT NULL REFERENCES personel(personel_id),
    yil           NUMBER(4) NOT NULL CHECK (yil BETWEEN 2000 AND 2100),
    brut_maas     NUMBER(12,2) NOT NULL CHECK (brut_maas > 0),
    departman     VARCHAR2(20) NOT NULL,
    -- Aynı personelin aynı yıl içinde birden fazla sözleşmesi olmasını engeller
    CONSTRAINT uq_sozlesme_personel_yil UNIQUE (personel_id, yil)
);

-- 3. VERGI_DILIM Tablosu: Yıla göre kademeli gelir vergisi dilimleri
CREATE TABLE vergi_dilim (
    vergi_id      NUMBER(19) GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    yil           NUMBER(4) NOT NULL CHECK (yil BETWEEN 2000 AND 2100),
    dilim_1       NUMBER(12,2) NOT NULL CHECK (dilim_1 >= 0),
    dilim_2       NUMBER(12,2),
    oran          NUMBER(5,2) NOT NULL CHECK (oran > 0 AND oran <= 100),
    -- Oracle'da birden fazla sütuna referans veren CHECK tablo düzeyinde tanımlanmalıdır (ORA-02438)
    CONSTRAINT chk_vergi_dilim_aralik CHECK (dilim_2 > dilim_1),
    CONSTRAINT uq_vergi_dilim_yil_alt UNIQUE (yil, dilim_1)
);

-- 4. BORDRO Tablosu: Aylık hesaplanan maaş ve kesinti sonuçları
CREATE TABLE bordro (
    bordro_id                NUMBER(19) GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    personel_id              NUMBER(19) NOT NULL REFERENCES personel(personel_id),
    yil                      NUMBER(4) NOT NULL CHECK (yil BETWEEN 2000 AND 2100),
    ay                       NUMBER(2) NOT NULL CHECK (ay BETWEEN 1 AND 12),
    brut_maas                NUMBER(12,2) NOT NULL CHECK (brut_maas > 0),
    ssk_isci                 NUMBER(12,2) NOT NULL CHECK (ssk_isci >= 0),
    ssk_isveren              NUMBER(12,2) NOT NULL CHECK (ssk_isveren >= 0),
    issizlik_isci            NUMBER(12,2) NOT NULL CHECK (issizlik_isci >= 0),
    issizlik_isveren         NUMBER(12,2) NOT NULL CHECK (issizlik_isveren >= 0),
    vergi_matrah             NUMBER(12,2) NOT NULL CHECK (vergi_matrah >= 0),
    aylik_gelir_vergisi      NUMBER(12,2) NOT NULL CHECK (aylik_gelir_vergisi >= 0),
    kumulatif_vergi_matrahi  NUMBER(12,2) NOT NULL CHECK (kumulatif_vergi_matrahi >= 0),
    damga_vergisi            NUMBER(12,2) NOT NULL CHECK (damga_vergisi >= 0),
    gelir_vergisi_istisna    NUMBER(12,2) NOT NULL CHECK (gelir_vergisi_istisna >= 0),
    net_ucret                NUMBER(12,2) NOT NULL CHECK (net_ucret >= 0),
    toplam_maliyet           NUMBER(12,2) NOT NULL CHECK (toplam_maliyet >= 0),
    -- Aynı personel için aynı yıl ve ayda mükerrer bordro üretilmesini önler
    CONSTRAINT uq_maas_personel_donem UNIQUE (personel_id, yil, ay)
);

PROMPT Tablolar basariyla olusturuldu (PERSONEL, SOZLESME, VERGI_DILIM, BORDRO).
