package com.myroyal

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class IconSwitchGateTest {
    private fun safeGate() = IconSwitchGate().apply { onScreenSafetyChanged(true) }

    @Test
    fun skipsUntilDartReportsASafeScreen() {
        assertFalse(IconSwitchGate().shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun appliesOnPlainBackgroundFromASafeScreen() {
        assertTrue(safeGate().shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun skipsWhenUserLeftFromAnUnsafeScreen() {
        val gate = safeGate()
        gate.onScreenSafetyChanged(false)
        assertFalse(gate.shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun skipsOnConfigurationChange() {
        assertFalse(safeGate().shouldApplyOnStop(isChangingConfigurations = true))
    }

    @Test
    fun skipsWhileWaitingForActivityResult() {
        val gate = safeGate()
        gate.onStartForResult()
        assertFalse(gate.shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun appliesAgainAfterResultArrives() {
        val gate = safeGate()
        gate.onStartForResult()
        gate.onResult()
        assertTrue(gate.shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun nestedFlowsWaitForTheLastResult() {
        val gate = safeGate()
        gate.onStartForResult()
        gate.onStartForResult()
        gate.onResult()
        assertFalse(gate.shouldApplyOnStop(isChangingConfigurations = false))
        gate.onResult()
        assertTrue(gate.shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun extraResultsNeverGoNegative() {
        val gate = safeGate()
        gate.onResult()
        gate.onStartForResult()
        assertFalse(gate.shouldApplyOnStop(isChangingConfigurations = false))
    }
}
