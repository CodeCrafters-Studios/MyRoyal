package com.myroyal

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class IconSwitchGateTest {
    @Test
    fun appliesOnPlainBackground() {
        assertTrue(IconSwitchGate().shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun skipsOnConfigurationChange() {
        assertFalse(IconSwitchGate().shouldApplyOnStop(isChangingConfigurations = true))
    }

    @Test
    fun skipsWhileWaitingForActivityResult() {
        val gate = IconSwitchGate()
        gate.onStartForResult()
        assertFalse(gate.shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun appliesAgainAfterResultArrives() {
        val gate = IconSwitchGate()
        gate.onStartForResult()
        gate.onResult()
        assertTrue(gate.shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun nestedFlowsWaitForTheLastResult() {
        val gate = IconSwitchGate()
        gate.onStartForResult()
        gate.onStartForResult()
        gate.onResult()
        assertFalse(gate.shouldApplyOnStop(isChangingConfigurations = false))
        gate.onResult()
        assertTrue(gate.shouldApplyOnStop(isChangingConfigurations = false))
    }

    @Test
    fun extraResultsNeverGoNegative() {
        val gate = IconSwitchGate()
        gate.onResult()
        gate.onStartForResult()
        assertFalse(gate.shouldApplyOnStop(isChangingConfigurations = false))
    }
}
