-- ============================================================================
-- 00_hepsini_calistir.sql
-- Tek komutla kurulum, hesaplama, rapor ve otomatik testler
-- ============================================================================
-- Kullanım (Docker):
--   docker compose exec -T oracle sqlplus -s -L bordro/bordro@//localhost/FREEPDB1 "@00_hepsini_calistir.sql"
-- Kullanım (kendi Oracle'ınız, SQL*Plus veya SQLcl ile sql/ klasöründe):
--   sqlplus kullanici/sifre@//host:1521/servis "@00_hepsini_calistir.sql"
--   (PowerShell'de @ ile başlayan argüman tırnak içinde yazılmalıdır.)
--
-- Herhangi bir adımda SQL hatası olursa işlem durur ve SQL*Plus sıfırdan
-- farklı çıkış koduyla kapanır. Tüm testler geçerse çıkış kodu 0'dır.
-- Not: 01_schema.sql bu şemadaki PERSONEL, SOZLESME, VERGI_DILIM ve BORDRO
--      tablolarını silip yeniden oluşturur.
-- ============================================================================

WHENEVER SQLERROR EXIT FAILURE ROLLBACK
WHENEVER OSERROR EXIT FAILURE
SET SERVEROUTPUT ON SIZE UNLIMITED

PROMPT
PROMPT ==================== 1/6 Sema (01_schema.sql) ====================
@@01_schema.sql

PROMPT
PROMPT ==================== 2/6 Baslangic verileri (02_seed_data.sql) ====================
@@02_seed_data.sql

PROMPT
PROMPT ==================== 3/6 GELIR_VERGISI_HESAPLA (03) ====================
@@03_gelir_vergisi_hesapla.sql

PROMPT
PROMPT ==================== 4/6 MAAS_HESAPLA (04) ====================
@@04_maas_hesapla.sql

PROMPT
PROMPT ==================== 5/6 2026 bordrolari ve Ekim raporu (05) ====================
@@05_calistir_ve_raporla.sql

PROMPT
PROMPT ==================== 6/6 Otomatik testler (06) ====================
@@06_testler.sql

PROMPT
PROMPT Tum adimlar basariyla tamamlandi.
EXIT SUCCESS
