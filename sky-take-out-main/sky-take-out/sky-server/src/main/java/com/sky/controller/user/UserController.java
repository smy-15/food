package com.sky.controller.user;

import com.sky.constant.JwtClaimsConstant;
import com.sky.context.BaseContext;
import com.sky.dto.UserLoginDTO;
import com.sky.entity.User;
import com.sky.properties.JwtProperties;
import com.sky.result.Result;
import com.sky.service.UserService;
import com.sky.utils.JwtUtil;
import com.sky.vo.UserLoginVO;
import io.swagger.annotations.Api;
import io.swagger.annotations.ApiOperation;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.Objects;

/**
 * 微信登录 & 用户偏好
 */
@RestController
@RequestMapping("/user/user")
@Api(tags = "C端用户相关接口")
@Slf4j
public class UserController {

    @Autowired
    private UserService userService;

    @Autowired
    private JwtProperties jwtProperties;

    /**
     * 微信登录
     * @param userLoginDTO
     * @return
     */
    @PostMapping("/login")
    @ApiOperation("微信登录")
    public Result<UserLoginVO> login(@RequestBody UserLoginDTO userLoginDTO) {
        log.info("微信用户登录：{}",userLoginDTO.getCode());

//        微信登录
        User user = userService.wxLogin(userLoginDTO);

//        为微信用户生成jwt令牌
        HashMap<String, Object> claims = new HashMap<>();
        claims.put(JwtClaimsConstant.USER_ID, user.getId());
        String token = JwtUtil.createJWT(jwtProperties.getUserSecretKey(), jwtProperties.getUserTtl(), claims);

        UserLoginVO userLoginVO = UserLoginVO.builder()
                .id(user.getId())
                .openid(user.getOpenid())
                .token(token)
                .build();
        return Result.success(userLoginVO);
    }

    /**
     * 获取当前用户信息（含口味偏好）
     */
    @GetMapping("/preference")
    @ApiOperation("获取当前用户口味偏好")
    public Result<User> getPreference() {
        Long userId = BaseContext.getCurrentId();
        User user = userService.getById(userId);
        // 脱敏：不返回 openid / idNumber / phone / avatar / createTime 等敏感或无关字段
        User vo = User.builder()
                .id(user.getId())
                .name(user.getName())
                .sex(user.getSex())
                .dietPreference(user.getDietPreference())
                .flavorPreference(user.getFlavorPreference())
                .build();
        return Result.success(vo);
    }

    /**
     * 更新当前用户口味偏好
     * 请求体示例：{ "dietPreference": "no_spicy,no_pork", "flavorPreference": "light,sweet" }
     */
    @PutMapping("/preference")
    @ApiOperation("更新当前用户口味偏好")
    public Result updatePreference(@RequestBody User preference) {
        Long userId = BaseContext.getCurrentId();
        userService.updatePreference(userId, preference.getDietPreference(), preference.getFlavorPreference());
        return Result.success();
    }

}
