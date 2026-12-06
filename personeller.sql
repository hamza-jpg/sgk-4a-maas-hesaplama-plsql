
CREATE TABLE PERSONEL (
personel_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
sicil_no VARCHAR(20) NOT NULL UNIQUE,
ad VARCHAR(50) NOT NULL,
soyad VARCHAR(50) NOT NULL,
dogum_tarihi DATE NOT NULL CHECK (dogum_tarihi <= CURRENT_DATE),
tc_no CHAR(11) NOT NULL UNIQUE CHECK (tc_no ~ '^[1-9][0-9]{10}$'),   
telefon_no VARCHAR(16) NOT NULL CHECK (telefon_no ~ '^\+[1-9][0-9]{7,14}$')  -- CHECK +905********* vb şeklinde yazılabilmesi için kontrol sağlar
);


//////////////////////////////////////////////////////////////////////////////

INSERT INTO personel(
	sicil_no, ad, soyad, dogum_tarihi, tc_no, telefon_no)
	VALUES 
	('000101', 'Ahmet', 'Yılmaz', '1990-05-23', '12345678901', '+905321234567'),
	('000102','Mehmet', 'Demir', '1985-11-12', '23456789012', '+905439876543'),
	('000103','Zeynep', 'Kaya', '1998-02-14', '34567890123', '+905459976543'),
	('000104', 'Ali', 'Çelik', '1990-06-21', '45678901234', '+905427376543'),
	('000106', 'Elif',  'Şahin',  '1992-03-17', '56789012345', '+905000000106'),
    ('000107', 'Burak', 'Aydın',  '1988-08-29', '67890123456', '+905000000107'),
    ('000108', 'Selin', 'Arslan', '1995-12-05', '78901234567', '+905000000108'),
    ('000109', 'Emre',  'Doğan',  '1983-01-21', '89012345678', '+905000000109'),
    ('000110', 'Merve', 'Koç',    '2000-06-11', '90123456789', '+905000000110'),
    ('000111', 'Can',   'Öztürk', '1979-10-30', '11223344556', '+905000000111');

--- NOT1 : Persone tablosunda primary key olan PERSONEL_ID, insert aşamasında otomatik olarak üretilmektedir.
--- NOT2 : Örnekte olduğu gibi farklı isimlerde en az ilave 10 personeli, INSERT komutu ile tabloya ekleyiniz,