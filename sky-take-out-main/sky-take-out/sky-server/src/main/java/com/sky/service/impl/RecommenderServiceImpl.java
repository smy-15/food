package com.sky.service.impl;

import com.alibaba.fastjson.JSON;
import com.alibaba.fastjson.JSONArray;
import com.alibaba.fastjson.JSONObject;
import com.sky.mapper.DishMapper;
import com.sky.service.RecommenderService;
import com.sky.utils.HttpClientUtil;
import com.sky.vo.DishVO;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.concurrent.TimeUnit;

/**
 * 推荐服务实现
 *
 * 调用链：
 *   1. 查 Redis 缓存 key = recommend:{userId}:{nRecs}
 *   2. miss → HTTP 调 Python 推荐微服务 /recommend/{userId}?n_recs={nRecs}
 *   3. Python 挂了 / 返回非 200 → 降级：查 MySQL 按销量取热门菜品
 *   4. 拿到 dishId 列表 → 批量查 dish 详情 → 写 Redis → 返回
 *
 * 所有降级 / 异常都**不会向上抛**，接口尽量返回非空列表。
 */
@Service
@Slf4j
public class RecommenderServiceImpl implements RecommenderService {

    private static final String CACHE_KEY_PREFIX = "recommend:";
    private static final long CACHE_TTL_SECONDS = 600L;  // 10 分钟

    @Value("${sky.recommend.python-service-url:http://localhost:8000}")
    private String pythonServiceUrl;

    @Autowired
    private RedisTemplate redisTemplate;

    @Autowired
    private DishMapper dishMapper;

    @Override
    public List<DishVO> getRecommendations(Long userId, int nRecs) {
        if (userId == null || userId <= 0) {
            log.warn("非法 userId: {}", userId);
            return Collections.emptyList();
        }
        if (nRecs < 1 || nRecs > 50) {
            nRecs = 10;
        }

        String cacheKey = CACHE_KEY_PREFIX + userId + ":" + nRecs;

        // 1. Redis 缓存
        try {
            @SuppressWarnings("unchecked")
            Object cached = redisTemplate.opsForValue().get(cacheKey);
            if (cached != null) {
                List<DishVO> result = parseDishIds((String) cached);
                if (!result.isEmpty()) {
                    return result;
                }
            }
        } catch (Exception e) {
            log.warn("Redis 读取失败，跳过缓存: {}", e.getMessage());
        }

        // 2. 调 Python 推荐微服务
        List<Long> dishIds = fetchFromPython(userId, nRecs);

        // 3. 降级：Python 没跑起来 → 查热门
        if (dishIds == null || dishIds.isEmpty()) {
            log.info("Python 推荐不可用，降级热门榜 userId={}", userId);
            dishIds = fetchHotFromMysql(nRecs);
        }

        if (dishIds == null || dishIds.isEmpty()) {
            return Collections.emptyList();
        }

        // 4. 批量查详情 + 写缓存
        List<DishVO> result = dishMapper.listByIds(dishIds);
        try {
            redisTemplate.opsForValue().set(cacheKey, JSON.toJSONString(dishIds),
                    CACHE_TTL_SECONDS, TimeUnit.SECONDS);
        } catch (Exception e) {
            log.warn("Redis 写缓存失败: {}", e.getMessage());
        }

        return result;
    }

    // ------------------------------------------------------------------
    // 内部方法
    // ------------------------------------------------------------------

    private List<Long> fetchFromPython(Long userId, int nRecs) {
        String url = pythonServiceUrl + "/recommend/" + userId + "?n_recs=" + nRecs;
        try {
            String body = HttpClientUtil.doGet(url, null);
            if (body == null || body.isEmpty()) {
                log.warn("Python 推荐服务返回空 body: {}", url);
                return null;
            }
            JSONObject json = JSON.parseObject(body);
            JSONArray items = json.getJSONArray("items");
            if (items == null || items.isEmpty()) {
                return null;
            }
            List<Long> ids = new ArrayList<>(items.size());
            for (int i = 0; i < items.size(); i++) {
                ids.add(items.getJSONObject(i).getLong("item_id"));
            }
            return ids;
        } catch (Exception e) {
            log.warn("Python 推荐服务调用失败 {}: {}", url, e.getMessage());
            return null;
        }
    }

    private List<Long> fetchHotFromMysql(int nRecs) {
        try {
            // 查数据库里按销量排序的在售菜品
            return dishMapper.listHotDishIds(nRecs);
        } catch (Exception e) {
            log.warn("降级热门榜查询失败: {}", e.getMessage());
            return Collections.emptyList();
        }
    }

    private List<DishVO> parseDishIds(String json) {
        try {
            JSONArray arr = JSON.parseArray(json);
            List<Long> ids = new ArrayList<>(arr.size());
            for (int i = 0; i < arr.size(); i++) {
                ids.add(arr.getLong(i));
            }
            if (ids.isEmpty()) {
                return Collections.emptyList();
            }
            return dishMapper.listByIds(ids);
        } catch (Exception e) {
            log.warn("缓存 JSON 解析失败: {}", e.getMessage());
            return Collections.emptyList();
        }
    }
}
