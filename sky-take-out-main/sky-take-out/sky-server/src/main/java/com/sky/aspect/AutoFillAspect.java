package com.sky.aspect;

import com.sky.annotation.AutoFill;
import com.sky.constant.AutoFillConstant;
import com.sky.context.BaseContext;
import com.sky.enumeration.OperationType;
import lombok.extern.slf4j.Slf4j;
import org.aspectj.lang.JoinPoint;
import org.aspectj.lang.Signature;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Before;
import org.aspectj.lang.annotation.Pointcut;
import org.aspectj.lang.reflect.MethodSignature;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;

import java.lang.reflect.Method;
import java.time.LocalDateTime;

/**
 * 自定义切面，实现公共字段自动填充处理逻辑
 */
@Aspect
@Component
@Slf4j
public class AutoFillAspect {

    /**
     * 切入点
     * com.sky.mapper包下包含AutoFill注解的所有类和方法
     */
    @Pointcut("execution(* com.sky.mapper.*.*(..)) && @annotation(com.sky.annotation.AutoFill)")
    public void autoFillPointCut() {

    }

    /**
     * 前置通知，在通知中进行公共字段的赋值
     */
    @Before("autoFillPointCut()")
    public void autoFill(JoinPoint joinPoint) {
        log.info("开始进行公共字段自动填充");

//        获取到当前拦截的方法上的数据库操作类型
//        获取方法签名对象
        MethodSignature signature = (MethodSignature) joinPoint.getSignature();

//        获取方法上的注解对象
        AutoFill autoFill = signature.getMethod().getAnnotation(AutoFill.class);

//        获取数据库操作类型
        OperationType operationType = autoFill.value();

//        获取到当前被拦截的方法的参数---实体对象
        Object[] args = joinPoint.getArgs();
        if (args == null || args.length == 0) {
            return;
        }

        Object entity = args[0];

//        转变赋值的数据
        LocalDateTime now = LocalDateTime.now();
        Long currentId = BaseContext.getCurrentId();

//        根据当前不同的操作类型，为对应的属性通过反射来赋值
        if (operationType == OperationType.INSERT) {
//            为4个公共字段赋值（字段不存在就跳过，兼容没有 createUser/updateUser 的表如 user）
            LocalDateTime finalNow = now;
            Long finalCurrentId = currentId;
            safeInvoke(entity, AutoFillConstant.SET_CREATE_TIME, LocalDateTime.class, finalNow);
            safeInvoke(entity, AutoFillConstant.SET_CREATE_USER, Long.class, finalCurrentId);
            safeInvoke(entity, AutoFillConstant.SET_UPDATE_TIME, LocalDateTime.class, finalNow);
            safeInvoke(entity, AutoFillConstant.SET_UPDATE_USER, Long.class, finalCurrentId);

        } else if (operationType == OperationType.UPDATE) {
//            为2个公共字段赋值
            safeInvoke(entity, AutoFillConstant.SET_UPDATE_TIME, LocalDateTime.class, now);
            safeInvoke(entity, AutoFillConstant.SET_UPDATE_USER, Long.class, currentId);
        }


    }

    /**
     * 安全地调用 setter——方法不存在就跳过，不抛异常。
     * 这样没有 createUser/updateUser 字段的表（如 user）也能正常 insert/update。
     */
    private void safeInvoke(Object entity, String methodName, Class<?> paramType, Object value) {
        try {
            Method setter = entity.getClass().getDeclaredMethod(methodName, paramType);
            setter.invoke(entity, value);
        } catch (NoSuchMethodException e) {
            // 该实体没有这个字段，跳过即可
            log.debug("{} 没有 {} 方法，跳过自动填充", entity.getClass().getSimpleName(), methodName);
        } catch (Exception e) {
            log.warn("自动填充 {} 失败: {}", methodName, e.getMessage());
        }
    }
}
