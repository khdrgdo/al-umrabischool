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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import sd.alumrabi.parent.ui.components.OmrabiSymbol
import sd.alumrabi.parent.ui.theme.*

@Composable
fun AnimatedSplashScreen(onSplashFinished: () -> Unit) {
    SystemBars(statusBar = Crimson900, darkIcons = false, navigationBar = Crimson900, navigationIconsDark = false)
    val emblemScale = remember { Animatable(.68f) }
    val emblemAlpha = remember { Animatable(0f) }
    val ringScale = remember { Animatable(.72f) }
    val ringAlpha = remember { Animatable(.0f) }
    val wordAlpha = remember { Animatable(0f) }
    val wordOffset = remember { Animatable(18f) }
    val rule = remember { Animatable(0f) }
    val exit = remember { Animatable(1f) }

    LaunchedEffect(Unit) {
        launch { ringAlpha.animateTo(1f, tween(480)); ringScale.animateTo(1.08f, tween(950, easing = FastOutSlowInEasing)) }
        launch { emblemAlpha.animateTo(1f, tween(320)) }
        emblemScale.animateTo(1f, spring(dampingRatio = .72f, stiffness = Spring.StiffnessLow))
        delay(100)
        launch { wordAlpha.animateTo(1f, tween(420, easing = FastOutSlowInEasing)) }
        launch { wordOffset.animateTo(0f, spring(dampingRatio = .82f, stiffness = Spring.StiffnessMediumLow)) }
        rule.animateTo(1f, tween(540, easing = FastOutSlowInEasing))
        delay(440)
        exit.animateTo(0f, tween(220))
        onSplashFinished()
    }

    Box(Modifier.fillMaxSize().background(Brush.linearGradient(listOf(Crimson900, Crimson800, CrimsonHeaderMid)))
        .graphicsLayer { alpha = exit.value }) {
        Box(Modifier.align(Alignment.Center).size(270.dp).scale(ringScale.value)
            .graphicsLayer { alpha = ringAlpha.value }.border(1.dp, OnBrand.copy(alpha = .15f), CircleShape))
        Box(Modifier.align(Alignment.Center).size(208.dp).scale(ringScale.value)
            .graphicsLayer { alpha = ringAlpha.value * .65f }.border(1.dp, OnBrand.copy(alpha = .12f), CircleShape))
        Column(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center) {
            Box(Modifier.size(142.dp).scale(emblemScale.value).graphicsLayer { alpha = emblemAlpha.value }
                .background(OnBrand, CircleShape).border(1.dp, OnBrand.copy(alpha = .5f), CircleShape),
                contentAlignment = Alignment.Center) {
                OmrabiSymbol(size = 92.dp, tint = Crimson800, description = "شعار العمرابي")
            }
            Spacer(Modifier.height(30.dp))
            Column(Modifier.graphicsLayer { alpha = wordAlpha.value; translationY = wordOffset.value },
                horizontalAlignment = Alignment.CenterHorizontally) {
                Text("العمرابي", style = MaterialTheme.typography.displaySmall, color = OnBrand,
                    fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
                Spacer(Modifier.height(5.dp))
                Text("بوابة أولياء الأمور", style = MaterialTheme.typography.bodyLarge,
                    color = OnBrand.copy(alpha = .78f), textAlign = TextAlign.Center)
            }
            Spacer(Modifier.height(25.dp))
            Box(Modifier.width(112.dp * rule.value).height(2.dp).background(OnBrand.copy(alpha = .8f), CircleShape))
        }
        Text("AL OMRABI  ·  PARENT PORTAL", style = MaterialTheme.typography.labelSmall,
            color = OnBrand.copy(alpha = .48f), modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = 34.dp))
    }
}
