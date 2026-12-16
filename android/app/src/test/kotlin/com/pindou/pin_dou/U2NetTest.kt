package com.pindou.pin_dou

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class U2NetTest {
    private val mean = floatArrayOf(0.485f, 0.456f, 0.406f)
    private val std = floatArrayOf(0.229f, 0.224f, 0.225f)

    /** [w]×[h] RGBA bytes from a function giving (r, g, b, a). */
    private fun rgba(w: Int, h: Int, at: (Int, Int) -> IntArray): ByteArray {
        val out = ByteArray(w * h * 4)
        for (y in 0 until h) for (x in 0 until w) {
            val c = at(x, y)
            val i = (y * w + x) * 4
            for (k in 0 until 4) out[i + k] = c[k].toByte()
        }
        return out
    }

    private fun normalised(v: Float, c: Int) = (v - mean[c]) / std[c]

    @Test
    fun `a uniform image normalises to the ImageNet constants`() {
        val input = U2Net.preprocess(rgba(8, 8) { _, _ -> intArrayOf(255, 255, 255, 255) }, 8, 8)
        assertEquals(U2Net.SIZE * U2Net.SIZE * 3, input.size)
        val last = (U2Net.SIZE * U2Net.SIZE - 1) * 3
        for (c in 0 until 3) {
            assertEquals(normalised(1f, c), input[c], 1e-5f)
            assertEquals(normalised(1f, c), input[last + c], 1e-5f)
        }
    }

    @Test
    fun `the brightest value scales the image`() {
        val input = U2Net.preprocess(rgba(4, 4) { _, _ -> intArrayOf(100, 50, 0, 255) }, 4, 4)
        assertEquals(normalised(1f, 0), input[0], 1e-5f)
        assertEquals(normalised(0.5f, 1), input[1], 1e-5f)
        assertEquals(normalised(0f, 2), input[2], 1e-5f)
    }

    @Test
    fun `transparent pixels are composited on white`() {
        val input = U2Net.preprocess(rgba(4, 4) { _, _ -> intArrayOf(0, 0, 0, 0) }, 4, 4)
        for (c in 0 until 3) assertEquals(normalised(1f, c), input[c], 1e-5f)
    }

    @Test
    fun `bilinear resize keeps a two-color split`() {
        val split = rgba(640, 2) { x, _ -> if (x < 320) intArrayOf(0, 0, 0, 255) else intArrayOf(255, 255, 255, 255) }
        val input = U2Net.preprocess(split, 640, 2)
        assertEquals(normalised(0f, 0), input[0], 1e-4f)
        assertEquals(normalised(0f, 0), input[159 * 3], 1e-4f)
        assertEquals(normalised(1f, 0), input[160 * 3], 1e-4f)
        assertEquals(normalised(1f, 0), input[319 * 3], 1e-4f)
    }

    @Test
    fun `output is min-max scaled to bytes`() {
        assertArrayEquals(byteArrayOf(0, 128.toByte(), 255.toByte()), U2Net.toMask(floatArrayOf(-2f, 0f, 2f)))
    }

    @Test
    fun `a flat output is an empty mask`() {
        assertArrayEquals(ByteArray(3), U2Net.toMask(floatArrayOf(0.3f, 0.3f, 0.3f)))
    }
}
