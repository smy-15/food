package com.sky.controller.user;

import com.sky.context.BaseContext;
import com.sky.result.Result;
import com.sky.service.RecommenderService;
import com.sky.vo.DishVO;
import io.swagger.annotations.Api;
import io.swagger.annotations.ApiOperation;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * C 端推荐接口 —— 首页个性化菜品推荐
 */
@RestController
@RequestMapping("/user/recommend")
@Api(tags = "C端推荐接口")
@Slf4j
public class RecommendController {

    @Autowired
    private RecommenderService recommenderService;

    /**
     * 获取当前用户个性化推荐菜品列表
     *
     * @param nRecs 返回条数，默认 10，取值 1-20
     */
    @GetMapping("/dishes")
    @ApiOperation("获取个性化菜品推荐")
    public Result<List<DishVO>> recommendDishes(
            @RequestParam(defaultValue = "10") Integer nRecs) {
        Long userId = BaseContext.getCurrentId();
        log.info("获取推荐 userId={}, nRecs={}", userId, nRecs);
        List<DishVO> result = recommenderService.getRecommendations(userId, nRecs);
        return Result.success(result);
    }
}
