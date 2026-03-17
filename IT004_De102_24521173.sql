CREATE DATABASE QLPT102
USE QLPT102
SET DATEFORMAT DMY
CREATE TABLE PHONGTRO
(
	MaPT char(5),
	TenPT nvarchar(50),
	DienTich float,
	GiaPT money,
	TinhTrangPT nvarchar(20),
	primary key (MaPT)
);
GO
CREATE TABLE CUDAN
(	
	MaCD char(5),
	HoTen nvarchar(50),
	CCCD nvarchar(12),
	DiaChi nvarchar(100),
	SoDT varchar(15),
	NgayThue smalldatetime,
	TrangThaiCD nvarchar(15)
	primary key (MaCD)
)
CREATE TABLE HOPDONG
(
	MaHD char(5),
	MaCD char(5),
	MaPT char(5),
	NgayKy smalldatetime,
	NgayHetHan smalldatetime,
	TrangThaiHD nvarchar(20),
	primary key (MaHD),
	foreign key (MaCD) references CUDAN(MaCD),
	foreign key (MaPT) references PHONGTRO(MaPT)
)
CREATE TABLE DICHVU
(
	MaDV char(5),
	TenDV nvarchar(50),
	DonGia money,
	primary key (MaDV)
)
CREATE TABLE PHIEUTINHTIEN
(
	MaPTT char(5),
	MaHD char(5),
	SoTienDichVu money,
	SoTienThucPT money,
	TongTienTT money,
	NgayTinhTien smalldatetime,
	TinhTrangTT nvarchar(20),
	PhuongThucTT nvarchar(20),
	primary key (MaPTT),
	foreign key (MaHD) references HOPDONG(MaHD),
)
CREATE TABLE CHITIETTTDV
(
	MaPTT char(5),
	MaDV char(5),
	ChiSoDV float,
	ThanhTien money,
	primary key (MaPTT,MaDV),
	foreign key (MaPTT) references PHIEUTINHTIEN(MaPTT),
	foreign key (MaDV) references DICHVU(MaDV)
)
--2.1
ALTER TABLE PHONGTRO ADD CONSTRAINT CK_GIA CHECK (GiaPT BETWEEN 500000 AND 20000000)
--2.2
ALTER TABLE CUDAN ADD CONSTRAINT CK_TT CHECK (TrangThaiCD IN (N'Đang ở',N'Đã rời đi'))
GO
--2.3
CREATE TRIGGER TRG_UPDATE_THANHTIEN
ON CHITIETTTDV
AFTER UPDATE
AS
BEGIN
    -- Chỉ xử lý khi cột ChiSoDV bị thay đổi
    IF UPDATE(ChiSoDV)
    BEGIN
        UPDATE CT
        SET ThanhTien = I.ChiSoDV * DV.DonGia
        FROM CHITIETTTDV CT
        JOIN inserted I ON CT.MaPTT = I.MaPTT AND CT.MaDV = I.MaDV
        JOIN DICHVU DV ON CT.MaDV = DV.MaDV;
    END
END
GO
--3.1
SELECT CD.MaCD, CD.HoTen, PT.MaPT, PT.TenPT
FROM CUDAN CD
JOIN HOPDONG HD ON HD.MaCD = CD.MaCD
JOIN PHONGTRO PT ON PT.MaPT = HD.MaPT
WHERE YEAR(HD.NgayHetHan) = 2024 AND HD.TrangThaiHD = N'Đã hết hạn';
--3.2
SELECT HD.MaHD, HD.MaPT
FROM HOPDONG HD
JOIN PHIEUTINHTIEN P ON P.MaHD = HD.MaHD
WHERE P.TinhTrangTT =N'Đã thanh toán' 
AND YEAR(P.NgayTinhTien) = 2024
EXCEPT
SELECT HD.MaHD, HD.MaPT
FROM HOPDONG HD
JOIN PHIEUTINHTIEN P ON P.MaHD = HD.MaHD
JOIN CHITIETTTDV CT ON CT.MaPTT = P.MaPTT
WHERE CT.ChiSoDV >= 5
--3.3
SELECT DV.MaDV, DV.TenDV
FROM DICHVU DV
WHERE DV.DonGia > 10000 
AND NOT EXISTS (
	SELECT 1
	FROM PHIEUTINHTIEN P
	WHERE P.NgayTinhTien = '15/12/2024'
	AND NOT EXISTS (
		SELECT 1
		FROM CHITIETTTDV CT
		WHERE CT.MaDV =DV.MaDV AND CT.MaPTT = P.MaPTT)
	)
--3.4
SELECT HD.MaHD, HD.MaCD, COUNT(P.MaPTT)
FROM HOPDONG HD
JOIN PHIEUTINHTIEN P ON P.MaHD = HD.MaHD
WHERE HD.TrangThaiHD = N'Đã hết hạn'
AND P.TinhTrangTT = N'Đã thanh toán' 
AND YEAR(P.NgayTinhTien) = 2024
GROUP BY HD.MaHD, HD.MaCD
--3.5
SELECT TOP 1 WITH TIES CD.MaCD, CD.HoTen
FROM CUDAN CD
JOIN HOPDONG HD ON HD.MaCD =CD.MaCD
JOIN PHIEUTINHTIEN P ON P.MaHD = HD.MaHD
WHERE YEAR(P.NgayTinhTien) = 2024
AND P.TinhTrangTT = N'Đã thanh toán'
GROUP BY CD.MaCD, CD.HoTen
HAVING SUM(P.TongTienTT) > 5000000
ORDER BY COUNT(DISTINCT HD.MaHD) ASC



