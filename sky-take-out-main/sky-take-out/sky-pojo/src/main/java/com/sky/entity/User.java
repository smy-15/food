package com.sky.entity;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class User implements Serializable {

    private static final long serialVersionUID = 1L;

    private Long id;

    //微信用户唯一标识
    private String openid;

    //姓名
    private String name;

    //手机号
    private String phone;

    //性别 0 女 1 男
    private String sex;

    //身份证号
    private String idNumber;

    //饮食偏好 多选逗号分隔 vegan,no_pork,no_seafood,no_spicy,halal
    private String dietPreference;

    //口味偏好 多选逗号分隔 light,heavy,sweet,sour,crispy
    private String flavorPreference;

    //头像
    private String avatar;

    //注册时间
    private LocalDateTime createTime;
}
