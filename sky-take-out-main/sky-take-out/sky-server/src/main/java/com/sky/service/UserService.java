package com.sky.service;

import com.sky.dto.UserLoginDTO;
import com.sky.entity.User;

public interface UserService {
    /**
     * 微信登录
     * @param userLoginDTO
     * @return
     */
    User wxLogin(UserLoginDTO userLoginDTO);

    /**
     * 更新用户口味偏好
     * @param userId
     * @param dietPreference
     * @param flavorPreference
     */
    void updatePreference(Long userId, String dietPreference, String flavorPreference);

    /**
     * 根据id获取用户信息（含偏好）
     * @param userId
     * @return
     */
    User getById(Long userId);
}
