package sd.alumrabi.parent.ui.components
import androidx.compose.animation.*
import androidx.compose.animation.core.*
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import sd.alumrabi.parent.ui.theme.*
object Routes {
 const val Splash="splash"; const val Login="login"; const val Home="home"; const val Results="results"; const val Attendance="attendance"; const val Fees="fees"; const val More="more"; const val Announcements="announcements"; const val Assistant="assistant"; const val Settings="settings"; const val Schedule="schedule"; const val Subjects="subjects"
}
enum class AppTab(val route:String,val label:String,val icon:ImageVector,val selectedIcon:ImageVector) {
 Home(Routes.Home,"الرئيسية",Icons.Outlined.Home,Icons.Filled.Home),
 Results(Routes.Results,"النتائج",Icons.Outlined.Grade,Icons.Filled.Grade),
 Attendance(Routes.Attendance,"الحضور",Icons.Outlined.EventAvailable,Icons.Filled.EventAvailable),
 Fees(Routes.Fees,"الرسوم",Icons.Outlined.Payments,Icons.Filled.Payments),
 More(Routes.More,"المزيد",Icons.Outlined.MoreHoriz,Icons.Filled.MoreHoriz)
}
val TabRoutes:Set<String> = AppTab.entries.map { it.route }.toSet()
@Composable
fun OmrabiBottomBar(currentRoute:String?,onSelect:(AppTab)->Unit,badges:Map<String,Int> = emptyMap()) {
 Surface(color=Paper,shadowElevation=14.dp,tonalElevation=0.dp) {
  Row(Modifier.fillMaxWidth().navigationBarsPadding().padding(horizontal=10.dp,vertical=7.dp),horizontalArrangement=Arrangement.SpaceAround,verticalAlignment=Alignment.CenterVertically) {
   AppTab.entries.forEach { tab ->
    val selected=currentRoute==tab.route
    val tint by animateColorAsState(if(selected) Crimson700 else Ink500,label="navTint")
    val marker by animateDpAsState(if(selected) 34.dp else 5.dp,spring(dampingRatio=.78f,stiffness=Spring.StiffnessMedium),label="navMarker")
    Column(Modifier.weight(1f).clip(RoundedCornerShape(15.dp)).clickable { onSelect(tab) }.padding(vertical=5.dp),horizontalAlignment=Alignment.CenterHorizontally) {
     Box(Modifier.height(4.dp).width(marker).clip(CircleShape).background(if(selected) Crimson600 else Color.Transparent))
     Box(Modifier.padding(top=5.dp).size(27.dp),contentAlignment=Alignment.Center) {
      AnimatedContent(targetState=selected,transitionSpec={ (fadeIn()+scaleIn(initialScale=.72f)) togetherWith fadeOut() },label="navIcon") { active ->
       Icon(if(active) tab.selectedIcon else tab.icon,contentDescription=null,tint=tint,modifier=Modifier.size(23.dp))
      }
      if((badges[tab.route]?:0)>0) Box(Modifier.align(Alignment.TopEnd).size(7.dp).clip(CircleShape).background(Crimson500))
     }
     Text(tab.label,style=MaterialTheme.typography.labelSmall,color=tint,maxLines=1)
    }
   }
  }
 }
}
