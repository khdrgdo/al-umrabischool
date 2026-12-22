package sd.alumrabi.parent.ui.screens

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import sd.alumrabi.parent.ui.components.OmrabiSymbol
import sd.alumrabi.parent.ui.theme.*

/**
 * Quiet brand introduction: a single spring-led emblem reveal, a measured wordmark,
 * and one short rule animation. No particle loops or decorative loading theatrics.
 */
@Composable
fun AnimatedSplashScreen(onSplashFinished: () -> Unit) {
    SystemBars(
        statusBar = Canvas,
        darkIcons = true,
        navigationBar = Canvas,
        navigationIconsDark = true
    )
    val logoScale = remember { Animatable(0.82f) }
    val logoAlpha = remember { Animatable(0f) }
    val titleAlpha = remember { Animatable(0f) }
    val ruleProgress = remember { Animatable(0f) }
    val exitAlpha = remember { Animatable(1f) }

    LaunchedEffect(Unit) {
        launch { logoAlpha.animateTo(1f, tween(360)) }
        logoScale.animateTo(
            1f,
            spring(dampingRatio = 0.78f, stiffness = Spring.StiffnessMediumLow)
        )
        delay(100)
        launch { titleAlpha.animateTo(1f, tween(300, easing = FastOutSlowInEasing)) }
        ruleProgress.animateTo(1f, tween(420, easing = FastOutSlowInEasing))
        delay(420)
        exitAlpha.animateTo(0f, tween(180))
        onSplashFinished()
    }

    Box(
        Modifier
            .fillMaxSize()
            .background(Canvas)
            .graphicsLayer { alpha = exitAlpha.value }
    ) {
        Box(
            Modifier
                .align(Alignment.TopEnd)
                .size(220.dp)
                .graphicsLayer { alpha = 0.55f }
                .background(Crimson50, CircleShape)
        )
        Column(
            Modifier.fillMaxSize(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Box(
                Modifier
                    .size(144.dp)
                    .graphicsLayer {
                        scaleX = logoScale.value
                        scaleY = logoScale.value
                        alpha = logoAlpha.value
                    }
                    .background(Paper, CircleShape)
                    .border(1.dp, Line, CircleShape),
                contentAlignment = Alignment.Center
            ) {
                OmrabiSymbol(size = 88.dp, tint = Crimson700, description = "شعار العمرابي")
            }
            Spacer(Modifier.height(28.dp))
            Text(
                "العمرابي",
                style = MaterialTheme.typography.displaySmall,
                color = Ink900,
                textAlign = TextAlign.Center,
                modifier = Modifier.graphicsLayer { alpha = titleAlpha.value }
            )
            Spacer(Modifier.height(6.dp))
            Text(
                "بوابة أولياء الأمور",
                style = MaterialTheme.typography.bodyLarge,
                color = Ink700,
                textAlign = TextAlign.Center,
                modifier = Modifier.graphicsLayer { alpha = titleAlpha.value }
            )
            Spacer(Modifier.height(22.dp))
            Box(
                Modifier
                    .width(104.dp * ruleProgress.value)
                    .height(3.dp)
                    .background(Crimson600, CircleShape)
            )
        }
    }
}
