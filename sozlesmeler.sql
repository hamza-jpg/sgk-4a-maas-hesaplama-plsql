CREATE TABLE SOZLESME(
sozlesme_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
personel_id BIGINT NOT NULL REFERENCES personel(personel_id),
yil SMALLINT NOT NULL CHECK (yil BETWEEN 2000 AND 2100),
brut_maas NUMERIC(12,2) NOT NULL CHECK (brut_maas > 0),
DEPARTMAN VARCHAR(20) NOT NULL 
);

///////////////////////////////////////////////////////////////////////////////
INSERT INTO sozlesme (personel_id, yil, brut_maas, engelli)
VALUES
    (1,  2025, 45000.00,  'MUHASEBE'),
    (1,  2026, 52500.00,  'MUHASEBE'),
    (2,  2025, 38750.50,  'FINANS'),
    (2,  2026, 61000.00,  'FINANS'),
    (3,  2025, 42300.00,  'MUHASEBE'),
    (3,  2026, 75000.00,  'MUHASEBE'),
    (4,  2025, 53000.00,  'URETIM'),
    (4,  2026, 88500.00,  'URETIM'),
    (5,  2025, 86000.00,  'YONETIM'),
    (5, 2026, 120000.00,  'YONETIM');
    (6,  2025, 35000.00,  'MUHASEBE'),
    (6,  2026, 50000.00,  'MUHASEBE'),
    (7,  2025, 48750.00,  'FINANS'),
    (7,  2026, 65000.00,  'FINANS'),
    (8,  2025, 52000.00,  'MUHASEBE'),
    (8,  2026, 78000.00,  'MUHASEBE'),
    (9,  2025, 48000.00,  'URETIM'),
    (9,  2026, 81500.00,  'URETIM'),
    (10, 2025, 69000.00,  'YONETIM'),
    (10, 2026, 100000.00,  'YONETIM');

--NOT: PERSONEL_ID bilgisinin , personel tablosundaki personeller için OTOMATİK üretilen PERSONEL_ID ile uyumlu olmasına dikkat ediniz
