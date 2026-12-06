# SGK 4-A Personel Maaş Hesaplama Sistemi (Oracle PL/SQL)

Manisa Celal Bayar Üniversitesi (CBÜ) — Veri Tabanı Yönetim Sistemleri (DBMS) dersi **Probel** uygulaması kapsamında **Oracle PL/SQL** ile geliştirilen SGK 4-A personel bordro ve maaş hesaplama projesi.

---

## Projenin Amacı

X şirketinde çalışan personellerin yıllık sözleşme verileri ve vergi dilimleri kullanılarak, verilen **yıl** ve **ay** için aylık maaş bordrolarının otomatik hesaplanması, `BORDRO` tablosuna kaydedilmesi ve dönemsel raporlama yapılmasıdır.

Proje 3 ana bileşenden oluşur:
1. **`GELIR_VERGISI_HESAPLA` (PL/SQL Function):** Kümülatif vergi matrahına göre `VERGI_DILIM` tablosundan **parçalı (kademeli) vergi dilimi geçişini** uygulayarak aylık gelir vergisini hesaplar.
2. **`MAAS_HESAPLA` (PL/SQL Procedure):** Verilen `p_YIL` ve `p_AY` için ilgili yılda sözleşmesi bulunan tüm personellerin SGK, işsizlik, damga vergisi, gelir vergisi, istisna, net ücret ve toplam işveren maliyetini hesaplayıp `BORDRO` tablosuna yazar.
3. **Ekim 2026 Rapor Sorgusu (`SELECT`):** Ocak–Aralık 2026 dönemi hesaplandıktan sonra Ekim 2026'da en yüksek maaş alan ilk 3 personeli listeler.

---

## Veritabanı Şeması (ER Diyagramı)

```mermaid
erDiagram
    PERSONEL ||--o{ SOZLESME : "yillik sozlesme"
    PERSONEL ||--o{ BORDRO : "aylik bordro"

    PERSONEL {
        NUMBER personel_id PK
        VARCHAR2 sicil_no UK
        VARCHAR2 ad
        VARCHAR2 soyad
        DATE dogum_tarihi
        CHAR tc_no UK
        VARCHAR2 telefon_no
    }

    SOZLESME {
        NUMBER sozlesme_id PK
        NUMBER personel_id FK
        NUMBER yil
        NUMBER brut_maas
        VARCHAR2 departman
    }

    VERGI_DILIM {
        NUMBER vergi_id PK
        NUMBER yil UK
        NUMBER dilim_1 UK
        NUMBER dilim_2
        NUMBER oran
    }

    BORDRO {
        NUMBER bordro_id PK
        NUMBER personel_id FK
        NUMBER yil
        NUMBER ay
        NUMBER brut_maas
        NUMBER ssk_isci
        NUMBER ssk_isveren
        NUMBER issizlik_isci
        NUMBER issizlik_isveren
        NUMBER vergi_matrah
        NUMBER aylik_gelir_vergisi
        NUMBER kumulatif_vergi_matrahi
        NUMBER damga_vergisi
        NUMBER gelir_vergisi_istisna
        NUMBER net_ucret
        NUMBER toplam_maliyet
    }
```

---

## Hesaplama Kuralları

Tüm parasal alanlar `NUMERIC(12,2)` (Oracle `NUMBER(12,2)`) formatındadır ve her adımda `ROUND(..., 2)` ile 2 ondalık basamağa yuvarlanır.

| Alan | Formül | Açıklama |
|---|---|---|
| `ssk_isci` | `brut_maas × 0.14` | Çalışan payı |
| `issizlik_isci` | `brut_maas × 0.01` | Çalışan payı |
| `ssk_isveren` | `brut_maas × 0.2175` | İşveren payı |
| `issizlik_isveren` | `brut_maas × 0.02` | İşveren payı |
| `vergi_matrah` | `brut_maas - ssk_isci - issizlik_isci` | Aylık gelir vergisi matrahı |
| `kumulatif_vergi_matrahi` | `önceki_aylar_matrah_toplamı + vergi_matrah` | Yıl başından itibaren kümülatif matrah |
| `aylik_gelir_vergisi` | `GELIR_VERGISI_HESAPLA(yil, matrah, kumulatif)` | Parçalı (kademeli) vergi dilimi hesabı |
| `gelir_vergisi_istisna` | `4211.00` | Sabit gelir vergisi istisnası |
| `odenecek_gv` | `GREATEST(aylik_gelir_vergisi - 4211, 0)` | Negatife düşmez |
| `damga_vergisi` | `brut_maas × 0.00759` | Çalışan payı |
| `net_ucret` | `brut - ssk_isci - issizlik_isci - odenecek_gv - damga_vergisi` | Çalışanın eline geçen net tutar |
| `toplam_maliyet` | `brut + ssk_isveren + issizlik_isveren` | İşverene toplam maliyet |

### Parçalı Vergi Dilimi Geçişi
Bir ay içerisinde personelin kümülatif vergi matrahı bir dilim sınırını aştığında (örneğin 2026 yılında `190.000 TL` sınırı), o ayın matrahının tamamı üst orandan vergilendirilmez; sınırın altında kalan kısım alt dilim oranıyla, sınırı aşan kısım üst dilim oranıyla hesaplanır.

---

## Proje Yapısı

```text
.
├── docker-compose.yml            # Oracle Database Free (23ai) kurulumu
├── README.md                     # Proje dokümantasyonu
├── sql/                          # Teslime hazır Oracle PL/SQL scriptleri
│   ├── 01_schema.sql             # Tablolar ve kısıtlar (Oracle uyumlu)
│   ├── 02_seed_data.sql          # 20+ personel, 2025-2026 sözleşmeleri ve vergi dilimleri
│   ├── 03_gelir_vergisi_hesapla.sql  # GELIR_VERGISI_HESAPLA fonksiyonu ve birim testleri
│   ├── 04_maas_hesapla.sql       # MAAS_HESAPLA prosedürü
│   └── 05_calistir_ve_raporla.sql    # 12 aylık bordro üretimi ve Ekim 2026 Top 3 raporu
└── ...                           # Ders sunumu ve orijinal ödev dosyaları
```

---

## Kurulum ve Çalıştırma (Docker + Oracle)

### 1. Oracle Veritabanını Başlatma
```bash
docker compose up -d
```
Container hazır olduğunda bağlantı bilgileri:
- **Host:** `localhost`
- **Port:** `1521`
- **Service Name:** `FREEPDB1`
- **Kullanıcı / Şifre:** `bordro` / `bordro`

> **VS Code ile Bağlanma:** *Oracle SQL Developer Extension for VSCode* eklentisini kurup yukarıdaki bilgilerle bağlanabilirsiniz.

### 2. SQL Scriptlerini Sırayla Çalıştırma (PowerShell)
```powershell
"EXIT;" | docker exec -i -e NLS_LANG=AMERICAN_AMERICA.AL32UTF8 oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 '@/sql/01_schema.sql'
"EXIT;" | docker exec -i -e NLS_LANG=AMERICAN_AMERICA.AL32UTF8 oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 '@/sql/02_seed_data.sql'
"EXIT;" | docker exec -i -e NLS_LANG=AMERICAN_AMERICA.AL32UTF8 oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 '@/sql/03_gelir_vergisi_hesapla.sql'
"EXIT;" | docker exec -i -e NLS_LANG=AMERICAN_AMERICA.AL32UTF8 oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 '@/sql/04_maas_hesapla.sql'
"EXIT;" | docker exec -i -e NLS_LANG=AMERICAN_AMERICA.AL32UTF8 oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 '@/sql/05_calistir_ve_raporla.sql'
```

---

## Doğrulama ve Canlı Test Sonuçları

Tüm scriptler **Oracle Database Free (23ai)** üzerinde canlı çalıştırılarak doğrulanmıştır.

### 1. `GELIR_VERGISI_HESAPLA` Birim Testleri

| Test Senaryosu | Hesaplanan GV (TL) | Beklenen GV (TL) | Durum |
|---|---:|---:|:---:|
| PDF Sayfa 2 Örneği (`34.000` matrah, `204.000` kümülatif) | `5.800,00` | `5.800,00` | ✅ |
| Alt Dilim %15 (`44.625` matrah, `180.000` kümülatif) | `6.693,75` | `6.693,75` | ✅ |
| Tam Sınır `190.000` (`44.625` matrah, `190.000` kümülatif) | `6.693,75` | `6.693,75` | ✅ |
| Dilim Aşımı Parçalı (`44.625` matrah, `200.000` kümülatif) | `7.193,75` | `7.193,75` | ✅ |
| Tamamen %20 Dilimi (`44.625` matrah, `240.000` kümülatif) | `8.925,00` | `8.925,00` | ✅ |

### 2. Örnek Hesap Doğrulaması (Ahmet Yılmaz — Brüt `52.500 TL`, 2026)

Sabit değerler PDF Bölüm 7 ile birebir örtüşmektedir: `ssk_isci = 7.350,00`, `issizlik_isci = 525,00`, `ssk_isveren = 11.418,75`, `issizlik_isveren = 1.050,00`, `vergi_matrah = 44.625,00`, `damga_vergisi = 398,48`, `toplam_maliyet = 64.968,75`.

| Ay | Kümülatif Matrah (TL) | Aylık GV (TL) | Net Ücret (TL) | Vergi Dilimi Notu |
|---:|---:|---:|---:|---|
| 1–4 | `44.625 → 178.500` | `6.693,75` | `41.743,77` | %15 dilimi |
| 5 | `223.125,00` | `8.350,00` | `40.087,52` | Parçalı geçiş (`11.500` × %15 + `33.125` × %20) |
| 6–8 | `267.750 → 357.000` | `8.925,00` | `39.512,52` | %20 dilimi |
| 9 | `401.625,00` | `9.038,75` | `39.398,77` | Parçalı geçiş (`43.000` × %20 + `1.625` × %27) |
| 10–12 | `446.250 → 535.500` | `12.048,75` | `36.388,77` | %27 dilimi |

### 3. Ekim 2026 En Yüksek Maaşlı İlk 3 Personel Raporu

| Sicil No | Ad Soyad | Departman | Brüt Maaş (TL) | Aylık GV (TL) | Net Ücret (TL) | Toplam Maliyet (TL) |
|---|---|---|---:|---:|---:|---:|
| `000120` | Büşra Erdoğan | YONETIM | `135.000,00` | `30.982,50` | `86.953,85` | `167.062,50` |
| `000106` | Elif Şahin | YONETIM | `120.000,00` | `27.540,00` | `77.760,20` | `148.500,00` |
| `000116` | Ayşe Korkmaz | FINANS | `112.000,00` | `25.704,00` | `72.856,92` | `138.600,00` |

### 4. Teslim Öncesi Kontrol Listesi

- [x] `PERSONEL` tablosunda 20 personel (10 hazır + 10 ek) var ve `personel_id` değerleri `SOZLESME` ile uyumlu.
- [x] `SOZLESME`'de 2025 ve 2026 için her personele satır eklenmiş (40 satır; `departman` sütunu ve yazım hataları düzeltilmiş).
- [x] `GELIR_VERGISI_HESAPLA` fonksiyonu parçalı dilim geçişini ve tam sınır değerlerini (`180.000`, `190.000`, `200.000`, `204.000`) doğru hesaplıyor.
- [x] `MAAS_HESAPLA` prosedürü Ocak–Aralık 2026 sırayla çalıştırıldı; `BORDRO`'da `12 × 20 = 240` satır mevcut ve mükerrer çalıştırma engelleniyor (`ORA-20003`).
- [x] Örnek hesaptaki (`52.500 TL`) tüm sabit ve aylık değerler kuruşu kuruşuna örtüşüyor.
- [x] Ekim 2026 ilk 3 personel `SELECT` sorgusu çalışıyor ve sonucu doğru sıralıyor.
- [x] Tüm SQL/PL/SQL dosyalarında açıklayıcı yorum satırları (dilim sınırı kuralı, yuvarlama, istisna mantığı) bulunuyor.
