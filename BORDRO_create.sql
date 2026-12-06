CREATE TABLE BORDRO(
BORDRO_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
personel_id BIGINT NOT NULL REFERENCES personel(Personel_id),
yil SMALLINT NOT NULL CHECK (yil BETWEEN 2000 AND 2100),
ay SMALLINT NOT NULL CHECK (ay BETWEEN 1 AND 12),
brut_maas NUMERIC (12,2) NOT NULL CHECK (brut_maas > 0),
ssk_isci NUMERIC (12,2) NOT NULL CHECK (ssk_isci >= 0),
ssk_isveren NUMERIC (12,2) NOT NULL CHECK (ssk_isveren >= 0),
issizlik_isci NUMERIC (12,2) NOT NULL CHECK (issizlik_isci >= 0),
issizlik_isveren NUMERIC (12,2) NOT NULL CHECK (issizlik_isveren >= 0),
vergi_matrah NUMERIC (12,2) NOT NULL CHECK (vergi_matrah >= 0),
aylik_gelir_vergisi NUMERIC (12,2) NOT NULL CHECK (aylik_gelir_vergisi >= 0),
kumulatif_vergi_matrahi NUMERIC (12,2) NOT NULL CHECK (kumulatif_vergi_matrahi >= 0),
damga_vergisi NUMERIC (12,2) NOT NULL CHECK (damga_vergisi >= 0),
gelir_vergisi_istisna NUMERIC (12,2) NOT NULL CHECK (gelir_vergisi_istisna >= 0),
net_ucret NUMERIC (12,2) NOT NULL CHECK (net_ucret >= 0),
toplam_maliyet NUMERIC (12,2) NOT NULL CHECK (toplam_maliyet >= 0),
CONSTRAINT uq_maas_personel_donem UNIQUE (personel_id, yil, ay)
);