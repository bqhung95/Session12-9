-- Tạo bảng customers (phải tạo trước vì orders tham chiếu đến)
CREATE TABLE s12.customers (
           customer_id SERIAL PRIMARY KEY,
           name VARCHAR(50) NOT NULL,
           email VARCHAR(50)
);

-- Tạo bảng products (phải tạo trước vì orders tham chiếu đến)
CREATE TABLE s12.pproducts (
          product_id SERIAL PRIMARY KEY,
          name VARCHAR(50) NOT NULL,
          price NUMERIC(10,2) NOT NULL,
          stock INT NOT NULL
);

-- Tạo bảng orders (tham chiếu đến customers và products)
CREATE TABLE s12.order (
        order_id SERIAL PRIMARY KEY,
        customer_id INT REFERENCES s12.customers(customer_id),
        product_id INT REFERENCES s12.pproducts(product_id),
        quantity INT NOT NULL,
        total_amount NUMERIC(12,2),
        order_date TIMESTAMP DEFAULT NOW()
);

INSERT INTO s12.customers (name, email) VALUES
        ('Nguyễn Văn A', 'nguyenvana@email.com'),
        ('Trần Thị B', 'tranthib@email.com');

INSERT INTO s12.pproducts (name, price, stock) VALUES
      ('Laptop Dell XPS', 25000000, 15),
      ('USB 64GB Kingston', 250000, 100);

INSERT INTO s12.order (customer_id, product_id, quantity) VALUES
       (1, 1, 3),   -- quantity = 3 (<5)
       (1, 1, 10),  -- quantity = 10 (>5)
       (2, 2, 7),   -- quantity = 7 (>5)
       (2, 2, 2);   -- quantity = 2 (<5)



-- Session A: Bắt đầu transaction với READ COMMITTED (mặc định)
BEGIN;

-- Lần đếm thứ nhất
SELECT COUNT(*) FROM s12.order WHERE quantity > 5;
-- Kết quả: 2

-- TẠI ĐIỂM NÀY: Session B sẽ thêm đơn hàng mới có quantity > 5

-- Lần đếm thứ hai (sau khi Session B commit)
SELECT COUNT(*) FROM s12.order WHERE quantity > 5;
-- Kết quả: 3 (đã thấy đơn hàng mới từ Session B)

COMMIT;

-----------------  Thực nghiệm 1: READ COMMITTED ---------------------------------
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

-- Kiểm tra isolation level hiện tại
SHOW TRANSACTION ISOLATION LEVEL;
-- Kết quả: read committed

-- Lần đếm thứ nhất
SELECT COUNT(*) as count_gt_5, 'First read' as read_time
FROM s12.orders
WHERE quantity > 5;

-- Session B: Thêm đơn hàng có quantity = 9 (>5)
INSERT INTO s12.order (customer_id, product_id, quantity, total_amount)
VALUES (1, 2, 9, 2250000);

-- Commit ngay
COMMIT;

-- Kiểm tra Session B thành công
SELECT order_id, quantity FROM s12.order WHERE quantity = 9;

-- Session A: Đọc lần thứ 2 (chưa COMMIT)
SELECT COUNT(*) as count_gt_5, 'Second read' as read_time
FROM s12.order
WHERE quantity > 5;

COMMIT;



------------------------------- Thực nghiệm 2: REPEATABLE READ --------------------------------
-- Xóa đơn hàng vừa thêm ở Session B
DELETE FROM s12.order WHERE quantity = 9;

-- Kiểm tra lại
SELECT COUNT(*) as count_gt_5 FROM s12.order WHERE quantity > 5;
-- Kết quả: 2



-- Session A: Bắt đầu transaction với REPEATABLE READ
BEGIN;
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;

-- Kiểm tra isolation level
SHOW TRANSACTION ISOLATION LEVEL;
-- Kết quả: repeatable read

-- Lần đếm thứ nhất
SELECT COUNT(*) as count_gt_5, 'First read' as read_time
FROM s12.order
WHERE quantity > 5;

-- Kết quả: count_gt_5 = 2


-- Session B: Thêm đơn hàng có quantity = 8 (>5)
INSERT INTO s12.order (customer_id, product_id, quantity, total_amount)
VALUES (2, 1, 8, 200000000);

-- Commit
COMMIT;

-- Kiểm tra đã thêm thành công
SELECT order_id, quantity FROM s12.order WHERE quantity = 8;
-- Kết quả: order_id = 5, quantity = 8

-- Session A: Đọc lần thứ 2 (chưa COMMIT)
SELECT COUNT(*) as count_gt_5, 'Second read' as read_time
FROM s12.order
WHERE quantity > 5;

COMMIT;

-- Sau commit, kiểm tra lại mới thấy
SELECT COUNT(*) as count_gt_5, 'After commit' as read_time
FROM s12.order
WHERE quantity > 5;
-- Kết quả: count_gt_5 = 3

