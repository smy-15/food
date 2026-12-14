package com.sky.service;

import com.sky.vo.DishVO;

import java.util.List;

/**
 * 推荐服务 —— 调 Python 微服务拿个性化推荐，不可用时降级热门榜。
 */
public interface RecommenderService {

    /**
     * 给指定用户返回 Top-N 推荐菜品。
     *
     * @param userId 用户 id
     * @param nRecs  返回条数（建议 5-20）
     * @return 推荐菜品列表（按分数/销量降序）
     */
    List<DishVO> getRecommendations(Long userId, int nRecs);
}
