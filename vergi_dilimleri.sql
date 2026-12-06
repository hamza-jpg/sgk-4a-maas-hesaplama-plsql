CREATE TABLE vergi_dilim(
vergi_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
yil SMALLINT NOT NULL CHECK (yil BETWEEN 2000 AND 2100),
dilim_1 NUMERIC(12,2) NOT NULL CHECK (dilim_1 >= 0),
dilim_2 NUMERIC(12,2) CHECK (dilim_2 > dilim_1),
oran NUMERIC(5,2) NOT NULL CHECK (oran > 0 AND oran <= 100),
UNIQUE (yil,dilim_1)
);

////////////////////////////////////////////////////////////////////////////

INSERT INTO vergi_dilim (yil, dilim_1, dilim_2, oran)
VALUES
    (2025,       0.00,  158000.00, 15),
    (2025,  158000.00,  330000.00, 20),
    (2025,  330000.00, 1200000.00, 27),
    (2025, 1200000.00, 4300000.00, 35),
    (2025, 4300000.00, 9999999.00, 40),

    (2026,       0.00,  190000.00, 15),
    (2026,  190000.00,  400000.00, 20),
    (2026,  400000.00, 1500000.00, 27),
    (2026, 1500000.00, 5300000.00, 35),
    (2026, 5300000.00, 9999999.00, 40);

