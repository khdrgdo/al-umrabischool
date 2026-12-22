package sd.alumrabi.parent.ui.components
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import sd.alumrabi.parent.ui.theme.*
object HeaderMetrics { val Login: Dp = 300.dp; val Home: Dp = 252.dp }
@Composable
fun BrandHeaderLayer(route: String?, modifier: Modifier = Modifier) {
 val density = LocalDensity.current
 val statusTop = with(density) { WindowInsets.statusBars.getTop(density).toDp() }
 BoxWithConstraints(modifier.fillMaxSize()) {
  val splash = route == null || route == Routes.Splash
  val target: Dp = when { splash -> maxHeight; route == Routes.Login -> statusTop + HeaderMetrics.Login; route == Routes.Home -> statusTop + HeaderMetrics.Home; else -> 0.dp }
  val height by animateDpAsState(target, tween(720, easing = FastOutSlowInEasing), label = "brandDepth")
  val corner by animateDpAsState(if (splash) 0.dp else 38.dp, tween(720, easing = FastOutSlowInEasing), label = "brandCorner")
  Box(Modifier.fillMaxWidth().height(height).background(Brush.linearGradient(listOf(Crimson800, CrimsonHeaderMid, Crimson600)), RoundedCornerShape(bottomStart = corner, bottomEnd = corner)))
 }
}
