/*
phần a: phân tích và thiết kế

1. phân tích input / output

input:
- p_patient_id int
- p_product_id int
- p_quantity int

output:
- p_message varchar(255)

để trả về thông báo trạng thái
cần dùng tham số out

lý do:
- out dùng để trả dữ liệu từ procedure ra ngoài
- phù hợp để trả chuỗi thông báo thành công hoặc thất bại


2. thiết kế luồng xử lý

bước 1:
bắt đầu transaction

bước 2:
lấy thông tin sản phẩm
- giá
- tồn kho

bước 3:
kiểm tra tồn kho
- nếu không đủ:
    rollback
    trả thông báo lỗi

bước 4:
lấy thông tin ví
- số dư
- trạng thái

bước 5:
kiểm tra ví có bị khóa không
- nếu inactive:
    rollback
    trả thông báo lỗi

bước 6:
tính tổng tiền

bước 7:
kiểm tra số dư ví
- nếu không đủ:
    rollback
    trả thông báo lỗi

bước 8:
trừ tồn kho sản phẩm

bước 9:
trừ tiền trong ví

bước 10:
commit transaction

bước 11:
trả thông báo thành công


3. biến cục bộ cần khai báo

- v_stock int
- v_price decimal(18,2)
- v_total decimal(18,2)
- v_balance decimal(18,2)
- v_status varchar(20)
*/
delimiter //

/* procedure xử lý mua thiết bị y tế */

create procedure ProcessEquipmentPurchase(
    in p_patient_id int,
    in p_product_id int,
    in p_quantity int,
    out p_message varchar(255)
)
begin

    /* khai báo biến */
    declare v_stock int;
    declare v_price decimal(18,2);
    declare v_total decimal(18,2);
    declare v_balance decimal(18,2);
    declare v_status varchar(20);


    /* rollback nếu lỗi sql */
    declare exit handler for sqlexception
    begin
        rollback;
        set p_message = 'Lỗi hệ thống';
    end;

    /* bắt đầu transaction */
    start transaction;

    /* lấy thông tin sản phẩm */
    select stock, price
    into v_stock, v_price
    from Products
    where product_id = p_product_id;

    /* kiểm tra tồn kho */
    if v_stock < p_quantity then
        rollback;
        set p_message = 'Thất bại: Kho không đủ sản phẩm';
    else
        /* lấy thông tin ví */
        select balance, status
        into v_balance, v_status
        from Wallets
        where patient_id = p_patient_id;

        /* kiểm tra trạng thái ví */
        if v_status = 'Inactive' then
            rollback;
            set p_message = 'Thất bại: Ví đang bị khóa';
        else
            /* tính tổng tiền */
            set v_total = p_quantity * v_price;

            /* kiểm tra số dư ví */
            if v_balance < v_total then
                rollback;
                set p_message = 'Thất bại: Số dư ví không đủ';
            else
                /* trừ tồn kho */
                update Products
                set stock = stock - p_quantity
                where product_id = p_product_id;
                
                /* trừ tiền ví */
                update Wallets
                set balance = balance - v_total
                where patient_id = p_patient_id;

                /* commit transaction */
                commit;
                set p_message = 'Thành công: Đã xử lý đơn hàng';
            end if;
        end if;
    end if;
end //
delimiter ;

/* kiểm thử mua hàng hợp lệ */
call ProcessEquipmentPurchase(
    1,
    1,
    1,
    @message
);
select @message;

/* kiểm thử lỗi out of stock */
call ProcessEquipmentPurchase(
    1,
    2,
    100,
    @message
);

select @message;
/* kiểm thử lỗi insufficient funds */
call ProcessEquipmentPurchase(
    2,
    1,
    1,
    @message
);
select @message;

/* kiểm thử lỗi locked account */
call ProcessEquipmentPurchase(
    3,
    1,
    1,
    @message
);

select @message;