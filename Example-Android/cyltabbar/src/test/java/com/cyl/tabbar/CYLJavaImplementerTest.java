package com.cyl.tabbar;

import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;

import android.content.Context;

import org.junit.Test;

/**
 * [EN] A Java class that implements the public interfaces with only the methods that have no body compiles and runs: a method added
 *      to them is a JVM default.
 * [CN] 只实现无方法体的方法的 Java 类即可实现公开接口并编译运行：接口新增的方法是 JVM 默认方法。
 */
public class CYLJavaImplementerTest {

    private static final class Delegate implements CYLTabBarControllerDelegate {
    }

    private static final class PlusButton implements CYLPlusButtonSubclassing {
        @Override
        public CYLPlusButton plusButton(Context context) {
            return new CYLPlusButton(context);
        }
    }

    @Test
    public void theNewMethodsNeedNoImplementation() {
        assertNotNull(new Delegate());
        assertTrue(new PlusButton().shouldSelectPlusChildViewController() == false);
        assertTrue(new PlusButton().keepsTabBarItemsSymmetric());
    }
}
