package com.ganjie.app.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.ganjie.app.ui.theme.Ganjie
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2

data class TrendPoint(
    val label: String,
    val fullLabel: String,
    val valueCents: Long
)

data class DonutSegment(
    val key: String,
    val name: String,
    val valueCents: Long,
    val color: Color
)

@Composable
fun TrendLineChart(
    points: List<TrendPoint>,
    activeIndex: Int,
    onSelectIndex: (Int) -> Unit,
    modifier: Modifier = Modifier
) {
    val c = Ganjie.colors
    if (points.isEmpty()) return

    Column(modifier = modifier.fillMaxWidth()) {
        Canvas(
            modifier = Modifier
                .fillMaxWidth()
                .height(104.dp)
                .pointerInput(points) {
                    detectTapGestures { offset ->
                        if (points.size == 1) {
                            onSelectIndex(0)
                            return@detectTapGestures
                        }
                        val padX = 12.dp.toPx()
                        val usableW = (size.width - padX * 2f).coerceAtLeast(1f)
                        val step = usableW / (points.size - 1)
                        val idx = ((offset.x - padX) / step)
                            .let { kotlin.math.round(it).toInt() }
                            .coerceIn(0, points.lastIndex)
                        onSelectIndex(idx)
                    }
                }
        ) {
            val padX = 12.dp.toPx()
            val padTop = 14.dp.toPx()
            val padBottom = 10.dp.toPx()
            val chartW = (size.width - padX * 2f).coerceAtLeast(1f)
            val chartH = (size.height - padTop - padBottom).coerceAtLeast(1f)
            val baseY = size.height - padBottom

            val maxVal = (points.maxOfOrNull { it.valueCents } ?: 10000L).coerceAtLeast(10000L)
            val coords = points.mapIndexed { idx, p ->
                val x = if (points.size == 1) padX + chartW / 2f
                else padX + (idx.toFloat() / (points.size - 1)) * chartW
                val y = padTop + (1f - p.valueCents.toFloat() / maxVal.toFloat()) * chartH
                Offset(x, y)
            }

            // Baseline
            drawLine(
                color = c.border,
                start = Offset(padX, baseY),
                end = Offset(size.width - padX, baseY),
                strokeWidth = 1.dp.toPx()
            )

            // Smooth cubic curve
            val linePath = Path().apply {
                moveTo(coords[0].x, coords[0].y)
                for (i in 1 until coords.size) {
                    val p0 = coords[i - 1]
                    val p1 = coords[i]
                    val cx = (p0.x + p1.x) / 2f
                    cubicTo(cx, p0.y, cx, p1.y, p1.x, p1.y)
                }
            }

            val areaPath = Path().apply {
                addPath(linePath)
                lineTo(coords.last().x, baseY)
                lineTo(coords.first().x, baseY)
                close()
            }

            drawPath(
                path = areaPath,
                brush = Brush.verticalGradient(
                    colors = listOf(c.accent.copy(alpha = 0.22f), Color.Transparent),
                    startY = padTop,
                    endY = baseY
                )
            )

            drawPath(
                path = linePath,
                color = c.accent,
                style = Stroke(width = 2.dp.toPx(), cap = StrokeCap.Round)
            )

            // Points
            val safeIdx = activeIndex.coerceIn(0, coords.lastIndex)
            coords.forEachIndexed { idx, pt ->
                val isSelected = idx == safeIdx
                if (isSelected) {
                    drawCircle(
                        color = c.accent.copy(alpha = 0.22f),
                        radius = 7.dp.toPx(),
                        center = pt
                    )
                    drawCircle(
                        color = c.accent,
                        radius = 3.8.dp.toPx(),
                        center = pt
                    )
                } else {
                    drawCircle(
                        color = c.surface,
                        radius = 2.5.dp.toPx(),
                        center = pt
                    )
                    drawCircle(
                        color = c.accent,
                        radius = 2.5.dp.toPx(),
                        center = pt,
                        style = Stroke(width = 1.5.dp.toPx())
                    )
                }
            }
        }

        // X-axis start / middle / end labels
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 6.dp),
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text = points.first().label, color = c.faint, fontSize = 11.sp)
            if (points.size >= 3) {
                Text(text = points[points.size / 2].label, color = c.faint, fontSize = 11.sp)
            }
            if (points.size >= 2) {
                Text(text = points.last().label, color = c.faint, fontSize = 11.sp)
            }
        }
    }
}

@Composable
fun DonutChart(
    segments: List<DonutSegment>,
    selectedKey: String?,
    centerName: String,
    centerPercent: Int,
    onSelectKey: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    val c = Ganjie.colors
    val total = segments.sumOf { it.valueCents }.coerceAtLeast(1L).toFloat()

    Box(
        modifier = modifier,
        contentAlignment = Alignment.Center
    ) {
        Canvas(
            modifier = Modifier
                .fillMaxSize()
                .pointerInput(segments) {
                    detectTapGestures { offset ->
                        val center = Offset(size.width / 2f, size.height / 2f)
                        val dx = offset.x - center.x
                        val dy = offset.y - center.y
                        val dist = kotlin.math.sqrt(dx * dx + dy * dy)
                        if (dist < minOf(size.width, size.height) * 0.22f) return@detectTapGestures
                        var angle = Math.toDegrees(atan2(dy.toDouble(), dx.toDouble())).toFloat() + 90f
                        if (angle < 0f) angle += 360f
                        var acc = 0f
                        for (seg in segments) {
                            val sweep = (seg.valueCents / total) * 360f
                            if (angle in acc..(acc + sweep)) {
                                onSelectKey(seg.key)
                                return@detectTapGestures
                            }
                            acc += sweep
                        }
                    }
                }
        ) {
            val baseStroke = 11.dp.toPx()
            val selStroke = 13.5.dp.toPx()
            val inset = selStroke / 2f + 2.dp.toPx()
            val arcSize = Size(size.width - inset * 2f, size.height - inset * 2f)
            val topLeft = Offset(inset, inset)

            // Track
            drawArc(
                color = c.surface2,
                startAngle = 0f,
                sweepAngle = 360f,
                useCenter = false,
                topLeft = topLeft,
                size = arcSize,
                style = Stroke(width = baseStroke)
            )

            val gapDeg = if (segments.size > 1) 2.2f else 0f
            var startAngle = -90f
            segments.forEach { seg ->
                val rawSweep = (seg.valueCents / total) * 360f
                val sweep = (rawSweep - gapDeg).coerceAtLeast(1.2f)
                val isSelected = selectedKey == seg.key
                val dimmed = selectedKey != null && !isSelected
                drawArc(
                    color = seg.color.copy(alpha = if (dimmed) 0.25f else 1f),
                    startAngle = startAngle,
                    sweepAngle = sweep,
                    useCenter = false,
                    topLeft = topLeft,
                    size = arcSize,
                    style = Stroke(width = if (isSelected) selStroke else baseStroke, cap = StrokeCap.Butt)
                )
                startAngle += rawSweep
            }
        }

        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            modifier = Modifier.padding(horizontal = 16.dp)
        ) {
            Text(
                text = centerName,
                color = c.faint,
                fontSize = 11.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
            Text(
                text = "$centerPercent%",
                color = c.ink,
                fontSize = 14.sp,
                fontWeight = FontWeight.SemiBold
            )
        }
    }
}
