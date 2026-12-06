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

### 2. SQL Scriptlerini Sırayla Çalıştırma
```bash
docker exec -i oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 < sql/01_schema.sql
docker exec -i oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 < sql/02_seed_data.sql
docker exec -i oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 < sql/03_gelir_vergisi_hesapla.sql
docker exec -i oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 < sql/04_maas_hesapla.sql
docker exec -i oracle-bordro sqlplus -s bordro/bordro@localhost:1521/FREEPDB1 < sql/05_calistir_ve_raporla.sql
```

---

## Doğrulama ve Test Sonuçları

*(Aşamalar tamamlandıkça canlı test çıktıları ve Ekim 2026 İlk 3 Personel tablosu bu bölüme eklenecektir.)*

- [ ] `PERSONEL` tablosunda en az 20 personel (10 hazır + 10 ek) ve uyumlu `personel_id` değerleri
- [ ] `SOZLESME` tablosunda tüm personeller için 2025 ve 2026 kayıtları (`departman` sütunu düzeltilmiş)
- [ ] `GELIR_VERGISI_HESAPLA` fonksiyonu dilim sınırı ve parçalı geçiş testleri
- [ ] `MAAS_HESAPLA` prosedürünün Ocak–Aralık 2026 boyunca çalıştırılması
- [ ] `52.500 TL` brüt maaş örnek değerleriyle kuruşu kuruşuna doğrulama
- [ ] Ekim 2026 en yüksek maaşlı ilk 3 personel `SELECT` raporu
