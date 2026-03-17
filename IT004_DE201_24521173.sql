CREATE DATABASE QLPT201
USE QLPT201
SET DATEFORMAT DMY
CREATE TABLE PHONGTRO
(
	MaPT char(5),
	TenPT nvarchar(50),
	DienTich float,
	LoaiPT nvarchar(15),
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
ALTER TABLE DICHVU ADD CONSTRAINT CK_GIA CHECK (DonGia BETWEEN 2000 AND 500000)
--2.2
ALTER TABLE PHONGTRO ADD CONSTRAINT CK_LOAI CHECK(LoaiPT IN (N'Kiot',N'Có gác xép',N'Không gác xép'))
GO
--2.3
CREATE TRIGGER TRG_INSERT_CTDV_201
ON CHITIETTTDV
AFTER INSERT
AS
BEGIN
    -- Bước 1: Cập nhật ThanhTien cho dòng vừa thêm (nếu đề yêu cầu tính tự động)
    -- Nhưng đề bài 2.3 bảo: "SoTienDichVu ... được tính bằng tổng thành tiền"
    -- Nghĩa là ta phải update bảng cha (PHIEUTINHTIEN)
    UPDATE PHIEUTINHTIEN
    SET SoTienDichVu = (
        SELECT ISNULL(SUM(CT.ThanhTien), 0)
        FROM CHITIETTTDV CT
        WHERE CT.MaPTT = PHIEUTINHTIEN.MaPTT
    )
    FROM PHIEUTINHTIEN P
    JOIN inserted I ON P.MaPTT = I.MaPTT;
END
GO
--3.1
SELECT P.MaPTT, P.MaHD, CT.ChiSoDV, CT.ThanhTien
FROM PHIEUTINHTIEN P
JOIN CHITIETTTDV CT ON CT.MaPTT = P.MaPTT
JOIN DICHVU DV ON CT.MaDV = DV.MaDV
WHERE YEAR(P.NgayTinhTien) = 2024 AND DV.TenDV = N'Điện'
--3.2
SELECT P.MaPT, P.TenPT
FROM PHONGTRO P
JOIN HOPDONG HD ON HD.MaPT = P.MaPT
WHERE P.LoaiPT = N'Không gác xép' AND YEAR(HD.NgayKy) = 2024
EXCEPT -- (Trừ đi những phòng dính líu tới hóa đơn > 4tr CK)
SELECT P.MaPT, P.TenPT
FROM PHONGTRO P
JOIN HOPDONG HD ON HD.MaPT = P.MaPT
JOIN PHIEUTINHTIEN PTT ON PTT.MaHD = HD.MaHD
WHERE PTT.TongTienTT > 4000000 AND PTT.PhuongThucTT = N'Chuyển khoản';
--3.3
SELECT CD.MaCD, CD.HoTen
FROM CUDAN CD
WHERE CD.TrangThaiCD = N'Đang ở'
AND NOT EXISTS (
	SELECT 1
	FROM PHONGTRO P
	WHERE P.LoaiPT = N'Kiot' AND P.DienTich = 40
	AND NOT EXISTS (
		SELECT 1
		FROM HOPDONG HD
		WHERE HD.MaCD =CD.MaCD AND HD.MaPT = P.MaPT)
	)
--3.4
SELECT CD.MaCD, CD.HoTen, COUNT(DISTINCT HD.MaHD) AS SOLUONG
FROM CUDAN CD
JOIN HOPDONG HD ON HD.MaCD = CD.MaCD
WHERE CD.TrangThaiCD = N'Đã rời đi' 
AND YEAR(HD.NgayKy) <= 2024 AND YEAR(HD.NgayKy) >= 2022
GROUP BY CD.MaCD, CD.HoTen
--3.5
SELECT TOP 1 WITH TIES HD.MaHD
FROM HOPDONG HD
JOIN PHIEUTINHTIEN P ON P.MaHD = HD.MaHD
JOIN CHITIETTTDV CT ON CT.MaPTT = P.MaPTT
JOIN DICHVU DV ON DV.MaDV = CT.MaDV
WHERE DV.TenDV = N'Điện' AND P.TinhTrangTT = N'Đã thanh toán'
GROUP BY HD.MaHD
HAVING COUNT(DISTINCT P.MaPTT) >=2
ORDER BY SUM(CT.ChiSoDV) ASC