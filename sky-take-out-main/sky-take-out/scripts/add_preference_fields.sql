-- ============================================================
-- 幂等 DDL：字段存在就跳过
-- 注意：MySQL 8.0 才支持 ADD COLUMN IF NOT EXISTS
-- ============================================================

ALTER TABLE user
    ADD COLUMN IF NOT EXISTS diet_preference   VARCHAR(255) NULL COMMENT '饮食偏好 多选逗号分隔' AFTER id_number,
    ADD COLUMN IF NOT EXISTS flavor_preference VARCHAR(255) NULL COMMENT '口味偏好 多选逗号分隔' AFTER diet_preference;

ALTER TABLE dish
    ADD COLUMN IF NOT EXISTS spice_level TINYINT NULL COMMENT '辣度 0不辣 1微辣 2中辣 3重辣' AFTER description;
