CREATE DATABASE QLPT101
USE QLPT101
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
	TrangThaiCD nvarchar(15),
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
	SoTienThuePT money,
	TongTienTT money,
	NgayTinhTien smalldatetime,
	TinhTrangTT nvarchar(20),
	PhuongThucTT nvarchar(20),
	primary key (MaPTT),
	foreign key (MaHD) references HOPDONG(MaHD)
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
ALTER TABLE PHONGTRO ADD CONSTRAINT CK_DIENTICH CHECK (DienTich BETWEEN 10 AND 50)
--2.2
ALTER TABLE PHIEUTINHTIEN ADD CONSTRAINT CK_TT CHECK (TinhTrangTT IN (N'Đã thanh toán',N'Chưa thanh toán'))
GO
--2.3
CREATE TRIGGER TRG_INSERT_CHITIET
ON CHITIETTTDV
AFTER INSERT
AS
BEGIN
    -- Cập nhật ThanhTien = ChiSoDV * DonGia cho dòng vừa thêm
    UPDATE CT
    SET ThanhTien = I.ChiSoDV * DV.DonGia
    FROM CHITIETTTDV CT
    JOIN inserted I ON CT.MaPTT = I.MaPTT AND CT.MaDV = I.MaDV
    JOIN DICHVU DV ON CT.MaDV = DV.MaDV;
END
GO
--3.1
SELECT P.MaPT, P.TenPT, CD.MaCD, CD.HoTen
FROM PHONGTRO P
JOIN HOPDONG HD ON HD.MaPT = P.MaPT
JOIN CUDAN CD ON CD.MaCD = HD.MaCD
WHERE P.GiaPT > 5000000 AND YEAR(HD.NgayKy) = 2024
--3.2
SELECT DV.MaDV, DV.TenDV
FROM DICHVU DV
JOIN CHITIETTTDV CT ON CT.MaDV = DV.MaDV
JOIN PHIEUTINHTIEN P ON P.MaPTT = CT.MaPTT
WHERE P.TinhTrangTT = N'Đã thanh toán'
AND P.MaHD = 'HD002' 
AND MONTH(P.NgayTinhTien) = 11 AND YEAR(P.NgayTinhTien) = 2024
INTERSECT
SELECT DV.MaDV, DV.TenDV
FROM DICHVU DV
JOIN CHITIETTTDV CT ON CT.MaDV = DV.MaDV
JOIN PHIEUTINHTIEN P ON P.MaPTT = CT.MaPTT
WHERE P.TinhTrangTT = N'Đã thanh toán'
AND P.MaHD = 'HD002' 
AND MONTH(P.NgayTinhTien) = 12  AND YEAR(P.NgayTinhTien) = 2024
--3.3
SELECT P.MaPTT, P.MaHD
FROM PHIEUTINHTIEN P
WHERE YEAR(P.NgayTinhTien) = 2024
AND NOT EXISTS (
	SELECT 1
	FROM DICHVU DV
	WHERE DV.DonGia <= 150000
	AND NOT EXISTS (
		SELECT 1
		FROM CHITIETTTDV CT
		WHERE CT.MaDV = DV.MaDV AND CT.MaPTT = P.MaPTT)
	)
--3.4
SELECT HD.MaHD, HD.MaCD, COUNT(DISTINCT P.MaPTT) AS SOLUONG
FROM HOPDONG HD
JOIN PHIEUTINHTIEN P ON P.MaHD = HD.MaHD
WHERE P.PhuongThucTT = N'Chuyển khoản'
AND YEAR(P.NgayTinhTien) = 2024
GROUP BY HD.MaHD, HD.MaCD
--3.5
SELECT CD.MACD, HOTEN
FROM CUDAN CD, HOPDONG HD, PHIEUTINHTIEN PTT
WHERE CD.MACD = HD.MACD
	AND HD.MAHD = PTT.MAHD
	AND YEAR(NGAYTINHTIEN) = 2024
	AND TINHTRANGTT = N'Đã thanh toán'
	AND CD.MACD IN (
			SELECT TOP 1 WITH TIES MACD
			FROM HOPDONG
			GROUP BY MACD
			ORDER BY COUNT(DISTINCT MAHD) DESC)
GROUP BY CD.MACD, HOTEN
HAVING SUM(TONGTIENTT) > 15000000