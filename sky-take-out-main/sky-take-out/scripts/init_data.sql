-- ============================================================
-- 苍穹外卖 sky_take_out 完整初始化脚本
-- 包含：建库、11 张表、基础数据（管理员/菜品/用户/订单）
-- 用途：给推荐引擎提供可训练的交互数据
-- ============================================================

CREATE DATABASE IF NOT EXISTS sky_take_out DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE sky_take_out;

SET FOREIGN_KEY_CHECKS = 0;

-- ============================================================
-- 1. 员工表（管理员 + 后台员工）
-- ============================================================
DROP TABLE IF EXISTS employee;
CREATE TABLE employee (
    id         BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    username   VARCHAR(32)  NOT NULL COMMENT '用户名',
    name       VARCHAR(32)  NOT NULL COMMENT '姓名',
    password   VARCHAR(100) NOT NULL COMMENT 'BCrypt 加密密码',
    phone      VARCHAR(11)  NOT NULL COMMENT '手机号',
    sex        VARCHAR(2)   NOT NULL COMMENT '性别 1男 0女',
    id_number  VARCHAR(18)  NOT NULL COMMENT '身份证号',
    status     INT          NOT NULL DEFAULT 1 COMMENT '状态 0禁用 1启用',
    create_time DATETIME    NOT NULL COMMENT '创建时间',
    update_time DATETIME    NOT NULL COMMENT '更新时间',
    create_user BIGINT       NOT NULL COMMENT '创建人',
    update_user BIGINT       NOT NULL COMMENT '修改人',
    UNIQUE KEY uk_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='员工表';

-- 密码明文 123456（项目用 MD5：e10adc3949ba59abbe56e057f20f883e）
INSERT INTO employee (id, username, name, password, phone, sex, id_number, status, create_time, update_time, create_user, update_user) VALUES
(1, 'admin',    '管理员',   'e10adc3949ba59abbe56e057f20f883e', '13800000000', '1', '110101199001011234', 1, NOW(), NOW(), 1, 1),
(2, 'zhangsan', '张三',     'e10adc3949ba59abbe56e057f20f883e', '13800000001', '1', '110101199202021234', 1, NOW(), NOW(), 1, 1),
(3, 'lisi',     '李四',     'e10adc3949ba59abbe56e057f20f883e', '13800000002', '0', '110101199303031234', 1, NOW(), NOW(), 1, 1);

-- ============================================================
-- 2. 用户表（C 端消费者）—— 加了 diet_preference / flavor_preference
-- ============================================================
DROP TABLE IF EXISTS user;
CREATE TABLE user (
    id                  BIGINT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    openid              VARCHAR(45) DEFAULT NULL COMMENT '微信 openid',
    name                VARCHAR(32) DEFAULT NULL COMMENT '昵称',
    phone               VARCHAR(11) DEFAULT NULL COMMENT '手机号',
    sex                 VARCHAR(2)  DEFAULT NULL COMMENT '性别 0女 1男',
    id_number           VARCHAR(18) DEFAULT NULL COMMENT '身份证号（用来算年龄）',
    diet_preference     VARCHAR(255) NULL COMMENT '饮食偏好 多选逗号分隔',
    flavor_preference   VARCHAR(255) NULL COMMENT '口味偏好 多选逗号分隔',
    avatar              VARCHAR(255) NULL COMMENT '头像',
    create_time         DATETIME    NOT NULL COMMENT '创建时间'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='C端用户表';

-- 5 个模拟用户，覆盖不同年龄/性别/偏好组合，给 LightFM 冷启动提供特征
INSERT INTO user (id, openid, name, phone, sex, id_number, diet_preference, flavor_preference, avatar, create_time) VALUES
(1001, 'o-abc-001', '小明',   '13900000001', '1', '110101199805051234', 'no_spicy',                 'light,sweet', NULL, NOW()),
(1002, 'o-abc-002', '小红',   '13900000002', '0', '110101199508081234', 'vegan,no_seafood',         'light',       NULL, NOW()),
(1003, 'o-abc-003', '老王',   '13900000003', '1', '110101197812121234', '',                          'heavy',       NULL, NOW()),
(1004, 'o-abc-004', '小美',   '13900000004', '0', '110101200101011234', 'halal,no_pork',            'sweet',       NULL, NOW()),
(1005, 'o-abc-005', '阿强',   '13900000005', '1', '110101198809091234', 'no_spicy,no_seafood',      'light,crispy',NULL, NOW());

-- ============================================================
-- 3. 地址簿
-- ============================================================
DROP TABLE IF EXISTS address_book;
CREATE TABLE address_book (
    id          BIGINT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    user_id     BIGINT      NOT NULL COMMENT '用户 id',
    consignee   VARCHAR(50) NOT NULL COMMENT '收货人',
    sex         VARCHAR(2)  DEFAULT NULL COMMENT '性别',
    phone       VARCHAR(11) NOT NULL COMMENT '手机号',
    province_code VARCHAR(12) DEFAULT NULL,
    province_name VARCHAR(32) DEFAULT NULL COMMENT '省',
    city_code   VARCHAR(12) DEFAULT NULL,
    city_name   VARCHAR(32) DEFAULT NULL COMMENT '市',
    district_code VARCHAR(12) DEFAULT NULL,
    district_name VARCHAR(32) DEFAULT NULL COMMENT '区',
    detail      VARCHAR(200) NOT NULL COMMENT '详细地址',
    label       VARCHAR(100) DEFAULT NULL COMMENT '标签（家/公司）',
    is_default  INT         NOT NULL DEFAULT 0 COMMENT '是否默认 0否 1是'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='地址簿';

INSERT INTO address_book (user_id, consignee, sex, phone, province_name, city_name, district_name, detail, label, is_default) VALUES
(1001, '小明', '1', '13900000001', '湖北省', '武汉市', '洪山区', '光谷大道 100 号', '家', 1),
(1002, '小红', '0', '13900000002', '湖北省', '武汉市', '武昌区', '中南路 200 号',    '家', 1),
(1003, '老王', '1', '13900000003', '湖北省', '武汉市', '江汉区', '解放大道 300 号',  '公司', 1),
(1004, '小美', '0', '13900000004', '湖北省', '武汉市', '江岸区', '沿江大道 400 号',  '家', 1),
(1005, '阿强', '1', '13900000005', '湖北省', '武汉市', '汉阳区', '汉阳大道 500 号',  '公司', 1);

-- ============================================================
-- 4. 分类
-- ============================================================
DROP TABLE IF EXISTS category;
CREATE TABLE category (
    id           BIGINT      NOT NULL AUTO_INCREMENT PRIMARY KEY,
    type         INT         NOT NULL COMMENT '1菜品 2套餐',
    name         VARCHAR(32) NOT NULL COMMENT '分类名',
    sort         INT         NOT NULL DEFAULT 0 COMMENT '排序',
    status       INT         NOT NULL DEFAULT 1 COMMENT '0禁用 1启用',
    create_time  DATETIME    NOT NULL,
    update_time  DATETIME    NOT NULL,
    create_user  BIGINT      NOT NULL,
    update_user  BIGINT      NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='分类表';

INSERT INTO category (id, type, name, sort, status, create_time, update_time, create_user, update_user) VALUES
(1, 1, '川菜',   1, 1, NOW(), NOW(), 1, 1),
(2, 1, '湘菜',   2, 1, NOW(), NOW(), 1, 1),
(3, 1, '粤菜',   3, 1, NOW(), NOW(), 1, 1),
(4, 1, '盖饭',   4, 1, NOW(), NOW(), 1, 1),
(5, 1, '小吃',   5, 1, NOW(), NOW(), 1, 1),
(6, 1, '甜点饮品', 6, 1, NOW(), NOW(), 1, 1),
(10, 2, '精选套餐', 1, 1, NOW(), NOW(), 1, 1);

-- ============================================================
-- 5. 菜品（Dish）—— 加了 spice_level
-- ============================================================
DROP TABLE IF EXISTS dish;
CREATE TABLE dish (
    id          BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    category_id BIGINT       NOT NULL COMMENT '分类 id',
    name        VARCHAR(64)  NOT NULL COMMENT '菜名',
    price       DECIMAL(10,2) NOT NULL COMMENT '价格',
    image       VARCHAR(255) NULL COMMENT '图片 URL',
    description VARCHAR(255) NULL COMMENT '描述',
    spice_level TINYINT      NULL COMMENT '辣度 0不辣 1微辣 2中辣 3重辣',
    status      INT          NOT NULL DEFAULT 1 COMMENT '0停售 1起售',
    create_time DATETIME     NOT NULL,
    update_time DATETIME     NOT NULL,
    create_user BIGINT       NOT NULL,
    update_user BIGINT       NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='菜品表';

INSERT INTO dish (id, category_id, name, price, image, description, spice_level, status, create_time, update_time, create_user, update_user) VALUES
-- 川菜
(1,  1, '宫保鸡丁',   28.00, NULL, '经典川菜，酸甜微辣',  1, 1, NOW(), NOW(), 1, 1),
(2,  1, '麻婆豆腐',   22.00, NULL, '麻辣鲜香',           2, 1, NOW(), NOW(), 1, 1),
(3,  1, '水煮鱼',     58.00, NULL, '川菜招牌，肉质鲜嫩',  3, 1, NOW(), NOW(), 1, 1),
(4,  1, '回锅肉',     32.00, NULL, '肥而不腻',           2, 1, NOW(), NOW(), 1, 1),
-- 湘菜
(5,  2, '剁椒鱼头',   68.00, NULL, '湘菜经典，辣味十足',  3, 1, NOW(), NOW(), 1, 1),
(6,  2, '小炒黄牛肉', 48.00, NULL, '下饭神器',           2, 1, NOW(), NOW(), 1, 1),
(7,  2, '辣椒炒肉',   26.00, NULL, '家常湘菜',           2, 1, NOW(), NOW(), 1, 1),
-- 粤菜
(8,  3, '白切鸡',     45.00, NULL, '皮滑肉嫩',           0, 1, NOW(), NOW(), 1, 1),
(9,  3, '叉烧饭',     28.00, NULL, '蜜汁叉烧',           0, 1, NOW(), NOW(), 1, 1),
(10, 3, '清蒸鲈鱼',   78.00, NULL, '粤菜海鲜代表作',      0, 1, NOW(), NOW(), 1, 1),
-- 盖饭
(11, 4, '番茄鸡蛋盖饭', 16.00, NULL, '家常美味',        0, 1, NOW(), NOW(), 1, 1),
(12, 4, '红烧肉盖饭',   22.00, NULL, '肥而不腻',        0, 1, NOW(), NOW(), 1, 1),
(13, 4, '咖喱牛肉盖饭', 24.00, NULL, '浓郁咖喱',        1, 1, NOW(), NOW(), 1, 1),
(14, 4, '辣子鸡盖饭',   20.00, NULL, '香辣过瘾',        2, 1, NOW(), NOW(), 1, 1),
-- 小吃
(15, 5, '肉夹馍',     12.00, NULL, '陕西风味',           0, 1, NOW(), NOW(), 1, 1),
(16, 5, '煎饼果子',   10.00, NULL, '天津早餐',           0, 1, NOW(), NOW(), 1, 1),
(17, 5, '炸串',       15.00, NULL, '深夜食堂',           2, 1, NOW(), NOW(), 1, 1),
(18, 5, '麻辣烫',     25.00, NULL, '自选食材',           2, 1, NOW(), NOW(), 1, 1),
-- 甜点饮品
(19, 6, '芒果班戟',   18.00, NULL, '港式甜品',           0, 1, NOW(), NOW(), 1, 1),
(20, 6, '杨枝甘露',   16.00, NULL, '港式经典',           0, 1, NOW(), NOW(), 1, 1),
(21, 6, '珍珠奶茶',   14.00, NULL, '7分糖',              0, 1, NOW(), NOW(), 1, 1),
(22, 6, '鲜榨橙汁',   15.00, NULL, '100%纯鲜榨',         0, 1, NOW(), NOW(), 1, 1);

-- ============================================================
-- 6. 菜品口味（DishFlavor）—— 原项目结构
-- ============================================================
DROP TABLE IF EXISTS dish_flavor;
CREATE TABLE dish_flavor (
    id      BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    dish_id BIGINT       NOT NULL COMMENT '菜品 id',
    name    VARCHAR(32)  NOT NULL COMMENT '口味组名（如 甜度/温度）',
    value   VARCHAR(255) NOT NULL COMMENT '可选值 JSON，如 ["少冰","正常冰","去冰"]'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='菜品口味';

INSERT INTO dish_flavor (dish_id, name, value) VALUES
(19, '甜度', '["无糖","微糖","半糖","全糖"]'),
(19, '温度', '["热","常温","冰"]'),
(20, '甜度', '["无糖","微糖","半糖","全糖"]'),
(21, '甜度', '["无糖","微糖","半糖","全糖"]'),
(21, '温度', '["热","常温","冰"]'),
(22, '甜度', '["半糖","全糖"]');

-- ============================================================
-- 7. 套餐 + 套餐菜品
-- ============================================================
DROP TABLE IF EXISTS setmeal;
CREATE TABLE setmeal (
    id          BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    category_id BIGINT       NOT NULL,
    name        VARCHAR(64)  NOT NULL,
    price       DECIMAL(10,2) NOT NULL,
    status      INT          NOT NULL DEFAULT 1,
    description VARCHAR(255) NULL,
    image       VARCHAR(255) NULL,
    create_time DATETIME     NOT NULL,
    update_time DATETIME     NOT NULL,
    create_user BIGINT       NOT NULL,
    update_user BIGINT       NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='套餐';

INSERT INTO setmeal (id, category_id, name, price, status, description, image, create_time, update_time, create_user, update_user) VALUES
(1, 10, '单人豪华套餐', 48.00, 1, '宫保鸡丁 + 米饭 + 杨枝甘露', NULL, NOW(), NOW(), 1, 1),
(2, 10, '双人川菜套餐', 128.00, 1, '麻婆豆腐 + 水煮鱼 + 米饭 × 2 + 奶茶 × 2', NULL, NOW(), NOW(), 1, 1),
(3, 10, '轻食健康套餐', 38.00, 1, '番茄鸡蛋盖饭 + 鲜榨橙汁', NULL, NOW(), NOW(), 1, 1);

DROP TABLE IF EXISTS setmeal_dish;
CREATE TABLE setmeal_dish (
    id         BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    setmeal_id BIGINT       NOT NULL,
    dish_id    BIGINT       NOT NULL,
    name       VARCHAR(64)  NOT NULL COMMENT '冗余菜品名',
    price      DECIMAL(10,2) NOT NULL COMMENT '冗余菜品价',
    copies     INT          NOT NULL DEFAULT 1 COMMENT '份数'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='套餐-菜品关联';

INSERT INTO setmeal_dish (setmeal_id, dish_id, name, price, copies) VALUES
(1, 1,  '宫保鸡丁',  28.00, 1),
(1, 11, '番茄鸡蛋盖饭', 16.00, 1),
(1, 20, '杨枝甘露',  16.00, 1),
(2, 2,  '麻婆豆腐',  22.00, 1),
(2, 3,  '水煮鱼',    58.00, 1),
(2, 11, '番茄鸡蛋盖饭', 16.00, 2),
(2, 21, '珍珠奶茶',  14.00, 2),
(3, 11, '番茄鸡蛋盖饭', 16.00, 1),
(3, 22, '鲜榨橙汁',  15.00, 1);

-- ============================================================
-- 8. 购物车
-- ============================================================
DROP TABLE IF EXISTS shopping_cart;
CREATE TABLE shopping_cart (
    id        BIGINT       NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name      VARCHAR(64)  NULL COMMENT '菜品名（冗余）',
    image     VARCHAR(255) NULL,
    user_id   BIGINT       NOT NULL,
    dish_id   BIGINT       NULL COMMENT '菜品 id（加购了才算）',
    setmeal_id BIGINT      NULL COMMENT '套餐 id',
    dish_flavor VARCHAR(64) NULL COMMENT '选中口味',
    number    INT          NOT NULL DEFAULT 1,
    amount    DECIMAL(10,2) NOT NULL COMMENT '小计',
    create_time DATETIME   NULL COMMENT '创建时间'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='购物车';

INSERT INTO shopping_cart (name, image, user_id, dish_id, setmeal_id, dish_flavor, number, amount, create_time) VALUES
('宫保鸡丁',  NULL, 1001, 1,  NULL, NULL,    1, 28.00, NOW()),
('珍珠奶茶',  NULL, 1001, 21, NULL, '半糖,冰', 2, 28.00, NOW()),
('红烧肉盖饭', NULL, 1002, 12, NULL, NULL,    1, 22.00),
('白切鸡',    NULL, 1003, 8,  NULL, NULL,    1, 45.00),
('麻婆豆腐',  NULL, 1004, 2,  NULL, NULL,    1, 22.00),
('双人川菜套餐', NULL, 1005, NULL, 2, NULL, 1, 128.00);

-- ============================================================
-- 9. 订单主表 + 订单明细
--    status 枚举：1待付款 2待接单 3已接单 4派送中 5已完成 6已取消 7退款
-- ============================================================
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    id             BIGINT        NOT NULL AUTO_INCREMENT PRIMARY KEY,
    number         VARCHAR(32)   NOT NULL COMMENT '订单号',
    status         INT           NOT NULL DEFAULT 1,
    user_id        BIGINT        NOT NULL,
    address_book_id BIGINT       NULL,
    order_time     DATETIME      NOT NULL,
    checkout_time  DATETIME      NULL,
    pay_method     INT           NOT NULL DEFAULT 1 COMMENT '1微信 2支付宝',
    pay_status     INT           NOT NULL DEFAULT 0,
    amount         DECIMAL(10,2) NOT NULL COMMENT '总金额',
    remark         VARCHAR(200)  NULL,
    phone          VARCHAR(11)   NULL,
    address        VARCHAR(300)  NULL,
    consignee      VARCHAR(50)   NULL,
    cancel_reason  VARCHAR(200)  NULL,
    rejection_reason VARCHAR(200) NULL,
    estimate_delivery_time DATETIME NULL,
    delivery_status INT          NOT NULL DEFAULT 0,
    delivery_time  DATETIME      NULL,
    create_time    DATETIME      NOT NULL,
    update_time    DATETIME      NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单主表';

-- 造 5 个用户的真实已完成订单，每个用户 2-3 单，每单 2-4 个菜品
-- 这些交互数据是 LightFM 训练的核心输入
INSERT INTO orders (id, number, status, user_id, address_book_id, order_time, checkout_time, pay_method, pay_status, amount, remark, phone, address, consignee, create_time, update_time) VALUES
-- 用户 1001（小明，不吃辣，喜清淡/甜）：1 单已完成 + 1 单已接单
(1, '202512010001', 5, 1001, 1, '2025-12-01 12:00:00', '2025-12-01 12:05:00', 1, 1, 72.00, '少放辣椒', '13900000001', '武汉市洪山区光谷大道100号', '小明', NOW(), NOW()),
(2, '202512020001', 3, 1001, 1, '2025-12-02 18:30:00', '2025-12-02 18:35:00', 1, 1, 44.00, NULL,    '13900000001', '武汉市洪山区光谷大道100号', '小明', NOW(), NOW()),

-- 用户 1002（小红，素食/海鲜过敏，清淡）：2 单已完成
(3, '202511280001', 5, 1002, 2, '2025-11-28 12:10:00', '2025-11-28 12:15:00', 1, 1, 38.00, NULL, '13900000002', '武汉市武昌区中南路200号',   '小红', NOW(), NOW()),
(4, '20251130001',  5, 1002, 2, '2025-11-30 19:00:00', '2025-11-30 19:05:00', 1, 1, 54.00, NULL, '13900000002', '武汉市武昌区中南路200号',   '小红', NOW(), NOW()),

-- 用户 1003（老王，重口，50+）：1 单已完成
(5, '202512030001', 5, 1003, 3, '2025-12-03 12:30:00', '2025-12-03 12:35:00', 1, 1, 120.00, '多放辣', '13900000003', '武汉市江汉区解放大道300号', '老王', NOW(), NOW()),

-- 用户 1004（小美，清真/不吃猪肉，喜甜，20岁）：1 单已完成
(6, '202512040001', 5, 1004, 4, '2025-12-04 20:00:00', '2025-12-04 20:05:00', 1, 1, 40.00, NULL, '13900000004', '武汉市江岸区沿江大道400号', '小美', NOW(), NOW()),

-- 用户 1005（阿强，不吃辣/海鲜，喜清淡/脆，37岁）：1 单已完成 + 1 派送中
(7, '202512050001', 5, 1005, 5, '2025-12-05 12:20:00', '2025-12-05 12:25:00', 1, 1, 150.00, NULL, '13900000005', '武汉市汉阳区汉阳大道500号', '阿强', NOW(), NOW()),
(8, '202512060001', 4, 1005, 5, '2025-12-06 12:00:00', '2025-12-06 12:05:00', 1, 1, 40.00, NULL, '13900000005', '武汉市汉阳区汉阳大道500号', '阿强', NOW(), NOW());

DROP TABLE IF EXISTS order_detail;
CREATE TABLE order_detail (
    id          BIGINT        NOT NULL AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(64)   NOT NULL COMMENT '菜品名',
    image       VARCHAR(255)  NULL,
    order_id    BIGINT        NOT NULL,
    dish_id     BIGINT        NULL,
    setmeal_id  BIGINT        NULL,
    dish_flavor VARCHAR(64)   NULL,
    number      INT           NOT NULL,
    amount      DECIMAL(10,2) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单明细';

INSERT INTO order_detail (name, image, order_id, dish_id, setmeal_id, dish_flavor, number, amount) VALUES
-- 订单 1（小明，轻辣/甜）：宫保鸡丁 + 番茄鸡蛋 + 杨枝甘露
('宫保鸡丁',    NULL, 1, 1,  NULL, NULL,  1, 28.00),
('番茄鸡蛋盖饭', NULL, 1, 11, NULL, NULL,  1, 16.00),
('杨枝甘露',    NULL, 1, 20, NULL, NULL,  1, 16.00),
('珍珠奶茶',    NULL, 1, 21, NULL, '半糖', 1, 12.00),

-- 订单 2（小明，正在派送中）：红烧肉盖饭 + 珍珠奶茶
('红烧肉盖饭', NULL, 2, 12, NULL, NULL,  1, 22.00),
('珍珠奶茶',   NULL, 2, 21, NULL, '全糖,常温', 1, 14.00),
('炸串',       NULL, 2, 17, NULL, NULL,  1, 8.00),

-- 订单 3（小红，素食/海鲜过敏，清淡）：番茄鸡蛋 + 鲜榨橙汁
('番茄鸡蛋盖饭', NULL, 3, 11, NULL, NULL, 1, 16.00),
('红烧肉盖饭',   NULL, 3, 12, NULL, NULL, 1, 22.00),
('鲜榨橙汁',     NULL, 3, 22, NULL, NULL, 1, 15.00),

-- 订单 4（小红）：白切鸡 + 米饭 + 芒果班戟
('白切鸡',   NULL, 4, 8,  NULL, NULL,            1, 45.00),
('番茄鸡蛋盖饭', NULL, 4, 11, NULL, NULL,        1, 16.00),
('芒果班戟', NULL, 4, 19, NULL, '半糖,冰',       1, 18.00),

-- 订单 5（老王，重口，中辣以上）：水煮鱼 + 麻婆豆腐 + 米饭
('水煮鱼',    NULL, 5, 3,  NULL, NULL, 1, 58.00),
('麻婆豆腐',  NULL, 5, 2,  NULL, NULL, 1, 22.00),
('辣子鸡盖饭', NULL, 5, 14, NULL, NULL, 1, 20.00),
('珍珠奶茶',  NULL, 5, 21, NULL, '无糖', 2, 28.00),

-- 订单 6（小美，清真/不吃猪肉，喜甜）：咖喱牛肉 + 杨枝甘露
('咖喱牛肉盖饭', NULL, 6, 13, NULL, NULL,  1, 24.00),
('杨枝甘露',    NULL, 6, 20, NULL, NULL,  1, 16.00),

-- 订单 7（阿强，不吃辣/海鲜，清淡/脆）：宫保鸡丁 + 白切鸡 + 米饭 + 珍珠奶茶
('宫保鸡丁',   NULL, 7, 1,  NULL, NULL,  1, 28.00),
('白切鸡',     NULL, 7, 8,  NULL, NULL,  1, 45.00),
('番茄鸡蛋盖饭', NULL, 7, 11, NULL, NULL, 1, 16.00),
('珍珠奶茶',   NULL, 7, 21, NULL, '半糖', 3, 42.00),
('鲜榨橙汁',   NULL, 7, 22, NULL, NULL,  1, 15.00),

-- 订单 8（阿强，派送中）：番茄鸡蛋 + 芒果班戟
('番茄鸡蛋盖饭', NULL, 8, 11, NULL, NULL,        1, 16.00),
('芒果班戟',   NULL, 8, 19, NULL, '全糖,冰', 1, 18.00),
('炸串',       NULL, 8, 17, NULL, NULL,         1, 6.00);

SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================
-- 验证数据量
-- ============================================================
SELECT 'employee'     AS tbl, COUNT(*) AS cnt FROM employee     UNION ALL
SELECT 'user',              COUNT(*)      FROM user           UNION ALL
SELECT 'address_book',      COUNT(*)      FROM address_book   UNION ALL
SELECT 'category',          COUNT(*)      FROM category       UNION ALL
SELECT 'dish',              COUNT(*)      FROM dish           UNION ALL
SELECT 'dish_flavor',       COUNT(*)      FROM dish_flavor    UNION ALL
SELECT 'setmeal',           COUNT(*)      FROM setmeal        UNION ALL
SELECT 'setmeal_dish',      COUNT(*)      FROM setmeal_dish   UNION ALL
SELECT 'shopping_cart',     COUNT(*)      FROM shopping_cart  UNION ALL
SELECT 'orders',            COUNT(*)      FROM orders         UNION ALL
SELECT 'order_detail',      COUNT(*)      FROM order_detail;
