# SGK 4-A Personel Maaş Hesaplama Sistemi (Oracle PL/SQL)

[![Oracle testleri](https://github.com/hamza-jpg/sgk-4a-maas-hesaplama-plsql/actions/workflows/test.yml/badge.svg)](https://github.com/hamza-jpg/sgk-4a-maas-hesaplama-plsql/actions/workflows/test.yml)

Verilen **yıl** ve **ay** için personelin SGK, işsizlik, gelir vergisi (kümülatif ve parçalı dilim hesabıyla) ve damga vergisi kesintilerini hesaplayıp `BORDRO` tablosuna yazan Oracle PL/SQL çözümü. Probel'in CBÜ Veri Tabanı Yönetim Sistemleri dersinde verdiği SGK 4-A maaş hesaplama ödevi için hazırlanmıştır.

| Bileşen | Dosya | Görevi |
|---|---|---|
| `GELIR_VERGISI_HESAPLA` (function) | `sql/03_gelir_vergisi_hesapla.sql` | Kümülatif matraha göre aylık gelir vergisini **parçalı dilim geçişiyle** hesaplar |
| `MAAS_HESAPLA(p_YIL, p_AY)` (procedure) | `sql/04_maas_hesapla.sql` | O yıl sözleşmesi olan tüm personelin aylık bordrosunu hesaplar ve `BORDRO`'ya yazar |
| Ekim 2026 raporu (`SELECT`) | `sql/05_calistir_ve_raporla.sql` | Ocak–Aralık 2026 hesaplandıktan sonra Ekim'de en yüksek maaşı alan ilk 3 personeli listeler |
| Otomatik testler | `sql/06_testler.sql` | 48 test: ödev örnekleri, dilim sınırları, tüm satırlarda formül tutarlılığı, Türkçe karakterler, hata senaryoları |

## İçindekiler

- [Hızlı Başlangıç (Docker, tek komut)](#hızlı-başlangıç-docker-tek-komut)
  - [Docker olmadan](#docker-olmadan-mevcut-bir-oracle-veritabanında)
- [Proje Yapısı](#proje-yapısı)
- [Veritabanı Şeması (ER Diyagramı)](#veritabanı-şeması-er-diyagramı)
- [Hesaplama Kuralları](#hesaplama-kuralları)
  - [Parçalı vergi dilimi geçişi](#parçalı-vergi-dilimi-geçişi)
- [Tasarım Kararları](#tasarım-kararları)
  - [Hata kodları](#hata-kodları)
  - [Kapsam ve varsayımlar](#kapsam-ve-varsayımlar)
- [Testler](#testler)
  - [Örnek hesap: Ahmet Yılmaz](#örnek-hesap-ahmet-yılmaz-brüt-52500-tl-2026)
  - [Ekim 2026 en yüksek maaşlı ilk 3 personel](#ekim-2026-en-yüksek-maaşlı-ilk-3-personel)
- [Teslim Öncesi Kontrol Listesi](#teslim-öncesi-kontrol-listesi)
- [Yapay Zekâ Kullanımı](#yapay-zekâ-kullanımı)

---

## Hızlı Başlangıç (Docker, tek komut)

Gereken tek şey Docker. Komutlar PowerShell, bash ve Git Bash'te aynıdır (`"@..."` tırnakları PowerShell için gereklidir).

```sh
git clone https://github.com/hamza-jpg/sgk-4a-maas-hesaplama-plsql.git
cd sgk-4a-maas-hesaplama-plsql
docker compose up -d --wait
docker compose exec -T oracle sqlplus -s -L bordro/bordro@//localhost/FREEPDB1 "@00_hepsini_calistir.sql"
```

- `up -d --wait` veritabanı bağlantı kabul edene kadar bekler. İlk çalıştırmada Oracle imajı (~1,3 GB) indirilir; sonraki açılışlar ~20 saniye sürer.
- İkinci komut şemayı kurar, verileri yükler, function ve procedure'ü derler, Ocak–Aralık 2026 bordrolarını hesaplar, Ekim raporunu basar ve testleri çalıştırır (~1 saniye). Çıktının sonu:

```text
[PASS] C12 Cagiranin commit edilmemis isi korundu
------------------------------------------------------------
TEST SONUCU: 48/48 basarili

Tum adimlar basariyla tamamlandi.
```

Herhangi bir adımda SQL hatası olursa ya da bir test başarısız olursa işlem durur ve komut sıfırdan farklı çıkış koduyla biter. Komut tekrar tekrar çalıştırılabilir; her seferinde temiz kurulum yapar.

**Kendi aracınızla bağlanmak için** (SQL Developer, DBeaver vb.): Host `localhost`, Port `1522`, Service `FREEPDB1`, Kullanıcı/Şifre `bordro` / `bordro`.
Varsayılan port, makinede çalışan bir Oracle'ın 1521 portuyla çakışmasın diye 1522'dir ve yalnızca bu bilgisayardan erişilebilir (`127.0.0.1`). 1522 de doluysa başka bir port seçin: `ORACLE_PORT=1530 docker compose up -d --wait` (PowerShell: `$env:ORACLE_PORT=1530; docker compose up -d --wait`).

**Kapatmak ve silmek için:** `docker compose down -v`

### Docker olmadan (mevcut bir Oracle veritabanında)

Scriptler UTF-8'dir ve personel adlarında Türkçe karakterler vardır. SQL*Plus'ta istemci karakter seti UTF-8 olarak ayarlanmalıdır; aksi halde adlar veritabanına bozuk yazılır. Bu durumda `02_seed_data.sql` veri yüklemeden önce `ORA-20902` ile durur.

**SQL*Plus** (`sql/` klasöründe):

```powershell
# PowerShell
$env:NLS_LANG = "AMERICAN_AMERICA.AL32UTF8"
sqlplus kullanici/sifre@//host:1521/servis "@00_hepsini_calistir.sql"
```

```sh
# bash
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
sqlplus kullanici/sifre@//host:1521/servis "@00_hepsini_calistir.sql"
```

**SQLcl** (`sql/` klasöründe; NLS_LANG gerekmez):

```sh
sql kullanici/sifre@//host:1521/servis "@00_hepsini_calistir.sql"
```

SQLcl sonuç tablolarını kendi biçiminde gösterir (`COLUMN ... FORMAT` ayarlarını uygulamaz); hesaplanan değerler aynıdır.

**SQL Developer:** `01`–`06` dosyaları sırayla açılıp "Run Script" (F5) ile çalıştırılabilir. Dosya kodlamasının UTF-8 olduğundan emin olun (Tools > Preferences > Environment > Encoding).

`01_schema.sql` bağlanılan şemadaki `PERSONEL`, `SOZLESME`, `VERGI_DILIM` ve `BORDRO` tablolarını silip yeniden oluşturur. Docker'sız yol Windows'ta SQL*Plus 23.26 (Instant Client) ve SQLcl 26.3 ile test edilmiştir. Sözdizimi Oracle 12c ve sonrasıyla uyumludur (IDENTITY, `FETCH FIRST`); veritabanı tarafında Oracle 26ai Free üzerinde test edilmiştir.

---

## Proje Yapısı

```text
.
├── .github/workflows/test.yml       # Her push'ta Oracle'ı açıp tüm scriptleri ve testleri çalıştırır
├── docker-compose.yml               # Oracle Database 26ai Free (sürüm sabit, healthcheck'li)
├── README.md
└── sql/
    ├── 00_hepsini_calistir.sql      # 01..06'yı sırayla çalıştırır, hata olursa durur
    ├── 01_schema.sql                # Tablolar ve kısıtlar (Oracle uyumlu)
    ├── 02_seed_data.sql             # 20 personel, 2025-2026 sözleşmeleri, vergi dilimleri
    ├── 03_gelir_vergisi_hesapla.sql # GELIR_VERGISI_HESAPLA fonksiyonu
    ├── 04_maas_hesapla.sql          # MAAS_HESAPLA prosedürü
    ├── 05_calistir_ve_raporla.sql   # 12 aylık bordro üretimi, örnek dökümler, Ekim 2026 raporu
    └── 06_testler.sql               # 48 otomatik test (PASS/FAIL)
```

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

Ödevle gelen ham SQL dosyalarındaki PostgreSQL sözdizimi (`BIGINT`, `~` regex operatörü, `CHECK` içinde `CURRENT_DATE`) Oracle karşılıklarına (`NUMBER`, `REGEXP_LIKE`, sabit tarih alt sınırı) çevrilmiş; `sozlesmeler.sql`'deki `engelli` sütun adı `departman` olarak ve fazladan noktalı virgül düzeltilmiştir. Aynı personele aynı yıl için ikinci sözleşme girilmesini engelleyen `UNIQUE (personel_id, yil)` kısıtı eklenmiştir.

---

## Hesaplama Kuralları

Tüm parasal alanlar `NUMBER(12,2)`'dir ve her adımda `ROUND(..., 2)` ile 2 ondalığa yuvarlanır.

| Alan | Formül | Açıklama |
|---|---|---|
| `ssk_isci` | `brut_maas × 0.14` | Çalışan payı |
| `issizlik_isci` | `brut_maas × 0.01` | Çalışan payı |
| `ssk_isveren` | `brut_maas × 0.2175` | İşveren payı |
| `issizlik_isveren` | `brut_maas × 0.02` | İşveren payı |
| `vergi_matrah` | `brut_maas - ssk_isci - issizlik_isci` | Aylık gelir vergisi matrahı |
| `kumulatif_vergi_matrahi` | `önceki_aylar_matrah_toplamı + vergi_matrah` | Yıl başından bu aya kadar (bu ay dahil) |
| `aylik_gelir_vergisi` | `GELIR_VERGISI_HESAPLA(yil, matrah, kumulatif)` | Parçalı (kademeli) dilim hesabı |
| `gelir_vergisi_istisna` | `4211.00` | Sabit gelir vergisi istisnası |
| ödenecek GV | `GREATEST(aylik_gelir_vergisi - 4211, 0)` | Negatife düşmez (`BORDRO`'da ayrı sütunu yok) |
| `damga_vergisi` | `brut_maas × 0.00759` | Çalışan payı |
| `net_ucret` | `brut - ssk_isci - issizlik_isci - ödenecek_gv - damga_vergisi` | Çalışanın eline geçen |
| `toplam_maliyet` | `brut + ssk_isveren + issizlik_isveren` | İşverenin toplam yükü |

### Parçalı vergi dilimi geçişi

Bir ayda kümülatif matrah bir dilim sınırını aşarsa o ayın matrahının tamamı üst orandan vergilendirilmez: sınırın altında kalan kısım alt dilim oranıyla, aşan kısım üst dilim oranıyla hesaplanır. Ödevdeki örnek (34.000 TL matrah, kümülatif 170.000 → 204.000 TL):

- 20.000 TL × %15 = 3.000 TL
- 14.000 TL × %20 = 2.800 TL
- Aylık gelir vergisi = **5.800 TL**

Fonksiyon bunu genel olarak yapar: `(önceki kümülatif, yeni kümülatif]` aralığını kesiştiği her dilime bölüştürür. Tek ayda birden fazla sınır aşılsa da doğru sonuç verir (test A07).

---

## Tasarım Kararları

| Konu | Karar | Neden |
|---|---|---|
| Tek oran mı, parçalı mı? | Parçalı | Ödev dokümanı Bölüm 5 fonksiyonu tek oranla (`matrah × dilim oranı`) tarif ediyor, Bölüm 4'teki örnek ise parçalı hesap istiyor. Örnekle ve gerçek mevzuatla uyumlu olan parçalı hesap seçildi. |
| Dilim sınırı | `(alt, üst]` yarım açık aralık | Kümülatif tam 190.000 TL'de kalırsa alt dilimde kalır, çift sayım olmaz (test A03). |
| Son dilim | Üst sınırsız | Tablodaki 9.999.999 bir veri sınırıdır; bu tutarın üzerindeki matrahın vergisiz kalmaması için yılın en yüksek dilimi açık uçlu kabul edilir (test A08). |
| Dilim tablosunda boşluk | Hata verilir (ORA-20013) | Eksik tanımlı dilimlerle sessizce eksik vergi hesaplanmaz (test A13). |
| Ayların sırası | Önceki aylar eksikse hata (ORA-20005) | Kümülatif matrah önceki bordrolardan toplanır. Örneğin Ocak–Nisan hesaplanmadan Mayıs çalıştırılırsa vergi yanlış dilimden hesaplanırdı (test C07, C10). |
| Mükerrer çalıştırma | Dönem varsa hiçbir satır yazılmaz (ORA-20003) | Aynı ay iki kez hesaplanamaz. Yeniden hesaplamak için önce o dönemin kayıtları silinir (test C01–C02). |
| İşlem bütünlüğü | Dönem ya tamamen yazılır ya hiç yazılmaz | Hata olursa yalnızca prosedür başındaki `SAVEPOINT`'e dönülür; çağıranın önceki işi geri alınmaz (test C11–C12). Başarılı hesaplama sonunda `COMMIT` yapılır (toplu bordro işi). |
| Sözleşme–personel eşleşmesi | `sicil_no` üzerinden | `PERSONEL_ID` otomatik üretildiğinden sözleşmeler sabit ID yerine sicil numarasıyla bağlanır. |
| Rapordaki "maaş" | Net ücret | Çalışanın eline geçen tutar. Eşitlikte brüt maaş, sonra sicil no ile sıralanır; sonuç her çalıştırmada aynıdır. |

### Hata kodları

| Kod | Kaynak | Anlamı |
|---|---|---|
| `ORA-20001` | `MAAS_HESAPLA` | Geçersiz yıl |
| `ORA-20002` | `MAAS_HESAPLA` | Geçersiz ay (1–12 dışı veya NULL) |
| `ORA-20003` | `MAAS_HESAPLA` | Dönem zaten hesaplanmış (mükerrer) |
| `ORA-20004` | `MAAS_HESAPLA` | O yıl için sözleşmesi olan personel yok |
| `ORA-20005` | `MAAS_HESAPLA` | Personelin önceki ay bordrosu eksik (aylar sırayla hesaplanmalı) |
| `ORA-20010` | `GELIR_VERGISI_HESAPLA` | Parametre NULL |
| `ORA-20011` | `GELIR_VERGISI_HESAPLA` | Kümülatif matrah aylık matrahtan küçük |
| `ORA-20012` | `GELIR_VERGISI_HESAPLA` | O yıl için vergi dilimi tanımlı değil |
| `ORA-20013` | `GELIR_VERGISI_HESAPLA` | Vergi dilimlerinde boşluk veya çakışma var |

### Kapsam ve varsayımlar

Hesaplama ödevde verilen basitleştirilmiş kurallara birebir uyar. Gerçek bir bordro sisteminde aşağıdakiler de ele alınır:

- **Gelir vergisi istisnası:** Ödevde sabit 4.211 TL'dir. Bu tutar, 2026 asgari ücretinin vergi matrahına (28.075,50 TL) %15 uygulanmasıyla bulunan 4.211,33 TL'nin küsuratsız halidir. Mevzuatta istisna, asgari ücretin aynı kümülatif yöntemle hesaplanan gelir vergisidir ve asgari ücretin kümülatif matrahı 190.000 TL'yi aştığı aylarda artar.
- **Damga vergisi istisnası:** Mevzuatta brüt ücretin asgari ücrete isabet eden kısmı damga vergisinden istisnadır. Ödevde damga vergisi brüt maaşın tamamı üzerinden hesaplanır.
- **SGK prime esas kazanç tavanı:** Primler bir tavana kadar olan kazanç üzerinden hesaplanır. Bu veri setindeki en yüksek brüt maaş (135.000 TL) tavanın altında kaldığından sonuçları etkilemez.
- Oranlar ve istisna tutarı ödev gereği prosedürde sabit olarak tutulur. Üretimde bunlar, vergi dilimlerinde olduğu gibi yıla göre bir parametre tablosundan okunur.

---

## Testler

`sql/06_testler.sql` her testi `[PASS]` / `[FAIL]` olarak yazar; bir test bile başarısızsa komut hata koduyla biter. GitHub Actions her push'ta aynı komutu temiz bir Oracle üzerinde çalıştırır (yukarıdaki rozet).

| Grup | Kapsam |
|---|---|
| **A. Fonksiyon** (13 test) | Ödev örneği (5.800 TL), 180.000 / 190.000 / 200.000 / 240.000 sınır değerleri, 2025 dilimleri, tek ayda üç dilim, açık uçlu son dilim, sıfır matrah, ORA-20010…20013 |
| **B. 2026 bordroları** (23 test) | 240 satır (12 ay × 20 personel), ödev Bölüm 7 sabit değerleri, Mayıs/Eylül parçalı geçişleri, istisna altı maaş, **240 satırın tamamında** kümülatif matrah, gelir vergisi, net ücret ve maliyet formüllerinin tutarlılığı, Ekim raporu sırası, Türkçe karakterlerin bozulmadan kaydedilmesi |
| **C. Prosedür hata yolları** (12 test) | Mükerrer dönem, geçersiz yıl/ay, sözleşmesiz yıl, sıra dışı ay, yarım kalan dönemin tamamen geri alınması, çağıranın işinin korunması |

### Örnek hesap: Ahmet Yılmaz (Brüt 52.500 TL, 2026)

Sabit değerler ödev Bölüm 7 ile birebir aynıdır: `ssk_isci = 7.350,00`, `issizlik_isci = 525,00`, `ssk_isveren = 11.418,75`, `issizlik_isveren = 1.050,00`, `vergi_matrah = 44.625,00`, `damga_vergisi = 398,48`, `toplam_maliyet = 64.968,75`.

| Ay | Kümülatif Matrah (TL) | Aylık GV (TL) | Ödenecek GV (TL) | Net Ücret (TL) | Not |
|---:|---:|---:|---:|---:|---|
| 1–4 | `44.625 → 178.500` | `6.693,75` | `2.482,75` | `41.743,77` | %15 dilimi |
| 5 | `223.125,00` | `8.350,00` | `4.139,00` | `40.087,52` | Parçalı geçiş (`11.500` × %15 + `33.125` × %20) |
| 6–8 | `267.750 → 357.000` | `8.925,00` | `4.714,00` | `39.512,52` | %20 dilimi |
| 9 | `401.625,00` | `9.038,75` | `4.827,75` | `39.398,77` | Parçalı geçiş (`43.000` × %20 + `1.625` × %27) |
| 10–12 | `446.250 → 535.500` | `12.048,75` | `7.837,75` | `36.388,77` | %27 dilimi |

### Ekim 2026 en yüksek maaşlı ilk 3 personel

| Sicil No | Ad Soyad | Departman | Brüt Maaş (TL) | Ödenecek GV (TL) | Net Ücret (TL) | Toplam Maliyet (TL) |
|---|---|---|---:|---:|---:|---:|
| `000120` | Büşra Erdoğan | YONETIM | `135.000,00` | `26.771,50` | `86.953,85` | `167.062,50` |
| `000106` | Elif Şahin | YONETIM | `120.000,00` | `23.329,00` | `77.760,20` | `148.500,00` |
| `000116` | Ayşe Korkmaz | FINANS | `112.000,00` | `21.493,00` | `72.856,92` | `138.600,00` |

---

## Teslim Öncesi Kontrol Listesi

- [x] `PERSONEL` tablosunda 20 personel (10 hazır + 10 ek) var; sözleşmeler `sicil_no` üzerinden doğru `personel_id`'ye bağlanıyor.
- [x] `SOZLESME`'de 2025 ve 2026 için her personele satır var (40 satır; `departman` sütunu ve yazım hataları düzeltildi; yükleme sonrası eksik sözleşme kontrolü yapılıyor).
- [x] `GELIR_VERGISI_HESAPLA` doğru dilimi buluyor ve dilim geçişlerini parçalı hesaplıyor (180.000, 190.000, 200.000, 204.000, 240.000 ile test edildi).
- [x] `MAAS_HESAPLA` Ocak–Aralık 2026 sırayla çalıştırıldı; `BORDRO`'da her ay için 20 personelin satırı var (240 satır). Mükerrer ve sıra dışı çalıştırma engelleniyor.
- [x] Örnek hesaptaki (52.500 TL) tüm değerler kuruşu kuruşuna örtüşüyor.
- [x] Ekim 2026 ilk 3 personel `SELECT` sorgusu çalışıyor ve sonucu net ücrete göre büyükten küçüğe sıralıyor.
- [x] Tüm SQL/PL/SQL dosyalarında açıklayıcı yorumlar (dilim sınırı kuralı, yuvarlama, istisna mantığı) var.

---

## Yapay Zekâ Kullanımı

Şema, `GELIR_VERGISI_HESAPLA`, `MAAS_HESAPLA` ve rapor sorgusunun ilk sürümü tarafımdan yazılmıştır. Teslim öncesinde **Claude Code** (Anthropic) kod incelemesi (review) ve düzeltme amacıyla kullanılmıştır: kenar durum testleriyle bulunan üç hatanın (açık uçlu son dilim, sıra dışı ay hesaplaması, hata halinde işlemin geri alınması) düzeltilmesi, otomatik testler (`06_testler.sql`), tek komutluk kurulum, GitHub Actions ve bu README'nin düzenlenmesi bu süreçte yapılmıştır. Tüm değişiklikler tarafımdan incelenip onaylanmıştır.
