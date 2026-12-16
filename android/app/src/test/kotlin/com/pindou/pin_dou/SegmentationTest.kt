package com.pindou.pin_dou

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class SegmentationTest {
    private var loads = 0
    private var closes = 0

    /** A model whose output is all zeros, or that fails when [fails]. */
    private fun fake(fails: Boolean = false) = Segmentation {
        loads++
        object : MaskModel {
            override fun run(input: FloatArray): FloatArray {
                if (fails) throw IllegalStateException("inference failed")
                return FloatArray(U2Net.SIZE * U2Net.SIZE)
            }

            override fun close() {
                closes++
            }
        }
    }

    private val pixel = byteArrayOf(10, 20, 30, -1)

    @Test
    fun `each request loads the model and closes it when done`() {
        val segmentation = fake()
        segmentation.mask(pixel, 1, 1)
        segmentation.mask(pixel, 1, 1)
        assertEquals(2, loads)
        assertEquals(2, closes)
    }

    @Test
    fun `a failing run still closes the model`() {
        val segmentation = fake(fails = true)
        assertThrows(IllegalStateException::class.java) { segmentation.mask(pixel, 1, 1) }
        assertEquals(1, closes)
    }
}
