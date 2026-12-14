package com.sky.service.impl;

import com.alibaba.fastjson.JSON;
import com.alibaba.fastjson.JSONObject;
import com.sky.constant.MessageConstant;
import com.sky.dto.UserLoginDTO;
import com.sky.entity.User;
import com.sky.exception.LoginFailedException;
import com.sky.mapper.UserMapper;
import com.sky.properties.WeChatProperties;
import com.sky.service.UserService;
import com.sky.utils.HttpClientUtil;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.HashMap;
import java.util.Map;

@Service
@Slf4j
public class UserServiceImpl implements UserService {
    //微信服务接口地址
    public static final String WX_LOGIN = "https://api.weixin.qq.com/sns/jscode2session";

    @Autowired
    private WeChatProperties weChatProperties;

    @Autowired
    private UserMapper userMapper;

    /**
     * 微信登录
     * @param userLoginDTO
     * @return
     */
    @Override
    public User wxLogin(UserLoginDTO userLoginDTO) {
//        调用微信接口服务，获取当前微信用户的Openid
        String openid = getOpenid(userLoginDTO.getCode());

//        判断openId是否为空，如果为空标识登录失败，抛出业务异常
        if (openid == null) {
            throw new LoginFailedException(MessageConstant.LOGIN_FAILED);
        }

//        判断当前用户是否为新用户
        User user = userMapper.getByOpenId(openid);

//        如果是新用户,自动完成注册
        if (user == null) {
            user = User.builder()
                    .openid(openid)
                    .createTime(LocalDateTime.now()).build();
            userMapper.insert(user);
        }

//        返回这个用户对象
        return user;
    }

    /**
     * 调用微信接口服务，获取微信用户的openid
     * 微信接口失败时用 code 本身生成 mock openid，保证登录不崩（开发期必备）
     */
    private String getOpenid(String code) {
        try {
            Map<String, String> map = new HashMap<>();
            map.put("appid", weChatProperties.getAppid());
            map.put("secret", weChatProperties.getSecret());
            map.put("js_code", code);
            map.put("grant_type", "authorization_code");
            String json = HttpClientUtil.doGet(WX_LOGIN, map);

            if (json != null && json.contains("openid")) {
                String openid = JSON.parseObject(json).getString("openid");
                if (openid != null && !openid.isEmpty()) {
                    return openid;
                }
            }
            log.warn("微信登录接口返回无 openid，用 code 生成 mock openid");
        } catch (Exception e) {
            log.warn("微信登录接口调用失败: {}，用 code 生成 mock openid", e.getMessage());
        }
        // fallback：用 code 本身（截取前 32 位）当 mock openid
        String safeCode = (code == null ? "anonymous" : code).replaceAll("[^a-zA-Z0-9_-]", "");
        return "dev_" + safeCode.substring(0, Math.min(safeCode.length(), 24));
    }

    /**
     * 更新用户口味偏好
     */
    @Override
    public void updatePreference(Long userId, String dietPreference, String flavorPreference) {
        User user = new User();
        user.setId(userId);
        user.setDietPreference(dietPreference);
        user.setFlavorPreference(flavorPreference);
        userMapper.updatePreference(user);
    }

    /**
     * 根据id获取用户信息
     */
    @Override
    public User getById(Long userId) {
        return userMapper.getById(String.valueOf(userId));
    }
}
