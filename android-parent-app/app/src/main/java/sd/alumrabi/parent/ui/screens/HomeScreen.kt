@file:OptIn(ExperimentalMaterial3Api::class)
package sd.alumrabi.parent.ui.screens

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.slideInVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.AccessTime
import androidx.compose.material.icons.outlined.CalendarMonth
import androidx.compose.material.icons.outlined.Campaign
import androidx.compose.material.icons.outlined.EventAvailable
import androidx.compose.material.icons.outlined.Grade
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material.icons.outlined.Payments
import androidx.compose.material.icons.outlined.Schedule
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import java.time.LocalDate
import java.time.LocalDateTime
import sd.alumrabi.parent.data.model.*
import sd.alumrabi.parent.ui.components.*
import sd.alumrabi.parent.ui.theme.*
import sd.alumrabi.parent.util.Fmt
import sd.alumrabi.parent.util.attendanceSummary
import sd.alumrabi.parent.util.gradesSummary
import sd.alumrabi.parent.util.nextClass
import sd.alumrabi.parent.util.upcoming

@Composable
fun HomeScreen(
 guardian: GuardianInfo, children: List<LinkedChild>, selectedChildIndex: Int,
 announcements: List<AnnouncementItem>, events: List<CalendarEventItem>, readIds: Set<String>,
 connectionState: BackendConnectionState, lastSyncMillis: Long, isRefreshing: Boolean,
 onSelectChild: (Int) -> Unit, onRefresh: () -> Unit, onOpenRoute: (String) -> Unit,
 onSelectTab: (AppTab) -> Unit
) {
 SystemBars(statusBar = Crimson800, darkIcons = false)
 val child = children.getOrNull(selectedChildIndex)
 val unread = announcements.count { it.id !in readIds }
 PullToRefreshBox(isRefreshing = isRefreshing, onRefresh = onRefresh, modifier = Modifier.fillMaxSize()) {
  LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(bottom = 24.dp), verticalArrangement = Arrangement.spacedBy(0.dp)) {
   item {
    Column(Modifier.fillMaxWidth().statusBarsPadding().padding(top = 14.dp)) {
     Row(Modifier.fillMaxWidth().padding(horizontal = 22.dp), verticalAlignment = Alignment.CenterVertically) {
      Column(Modifier.weight(1f)) {
       Text(greeting(), style = MaterialTheme.typography.labelLarge, color = OnBrand.copy(alpha = .78f))
       Text(Fmt.shortName(guardian.fullName, 3), style = MaterialTheme.typography.headlineSmall, color = OnBrand, fontWeight = FontWeight.SemiBold, maxLines = 1)
       Text("مساحة متابعة الأسرة", style = MaterialTheme.typography.bodySmall, color = OnBrand.copy(alpha = .72f))
      }
      Box(Modifier.size(48.dp).clip(CircleShape).background(OnBrand.copy(alpha = .13f))
       .border(1.dp, OnBrand.copy(alpha = .22f), CircleShape).clickable { onOpenRoute(Routes.Announcements) },
       contentAlignment = Alignment.Center) {
       Icon(Icons.Outlined.Notifications, null, tint = OnBrand, modifier = Modifier.size(23.dp))
       if (unread > 0) Box(Modifier.align(Alignment.TopEnd).padding(7.dp).size(8.dp).clip(CircleShape).background(Color(0xFFFFD36A)))
      }
     }
     Spacer(Modifier.height(20.dp))
     if (children.isNotEmpty()) {
      val pager = rememberPagerState(initialPage = selectedChildIndex.coerceIn(0, children.lastIndex), pageCount = { children.size })
      LaunchedEffect(pager.currentPage) { if (pager.currentPage != selectedChildIndex) onSelectChild(pager.currentPage) }
      LaunchedEffect(selectedChildIndex) { if (pager.currentPage != selectedChildIndex) pager.animateScrollToPage(selectedChildIndex) }
      HorizontalPager(state = pager, contentPadding = PaddingValues(horizontal = 22.dp), pageSpacing = 12.dp) { page ->
       StudentIdentityCard(children[page], page, page == pager.currentPage)
      }
      if (children.size > 1) {
       Spacer(Modifier.height(12.dp))
       Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.Center) {
        repeat(children.size) { index ->
         Box(Modifier.padding(horizontal = 3.dp).width(if (pager.currentPage == index) 22.dp else 6.dp).height(5.dp)
          .clip(CircleShape).background(if (pager.currentPage == index) OnBrand else OnBrand.copy(alpha = .35f)))
        }
       }
      }
     } else Spacer(Modifier.height(12.dp))
     Spacer(Modifier.height(24.dp))
    }
   }
   if (connectionState != BackendConnectionState.CONNECTED_LIVE) {
    item { SyncNotice(connectionState, lastSyncMillis, Modifier.padding(horizontal = 20.dp, vertical = 10.dp)) }
   }
   if (child == null) {
    item { StatePanel(title = "لا يوجد ابن مرتبط", message = noChildMessage(), modifier = Modifier.padding(20.dp)) }
   } else {
    item {
     AnimatedVisibility(true, enter = fadeIn(tween(360)) + slideInVertically(tween(360)) { it / 8 }) {
      TodayFocus(child, Modifier.padding(horizontal = 20.dp, vertical = 5.dp), onOpenRoute)
     }
    }
    item { ServicesSection(child, Modifier.padding(top = 22.dp), onOpenRoute, onSelectTab) }
    val important = announcements.firstOrNull { (it.priority == "urgent" || it.priority == "important") && it.id !in readIds }
    if (important != null) item { AttentionCard(important, Modifier.padding(horizontal = 20.dp, vertical = 20.dp)) { onOpenRoute(Routes.Announcements) } }
    val future = events.upcoming().take(3)
    if (future.isNotEmpty()) item { AgendaSection(future, Modifier.padding(top = 5.dp, bottom = 18.dp)) { onOpenRoute(Routes.Announcements) } }
   }
   item { Text("آخر مزامنة  ·  " + Fmt.lastSync(lastSyncMillis), style = MaterialTheme.typography.labelSmall, color = Ink500, modifier = Modifier.fillMaxWidth().padding(horizontal = 22.dp, vertical = 14.dp)) }
  }
 }
}

@Composable
private fun StudentIdentityCard(child: LinkedChild, index: Int, selected: Boolean) {
 val scale by animateFloatAsState(if (selected) 1f else .965f, spring(dampingRatio = .78f), label = "studentCardScale")
 val attendance = child.attendance.attendanceSummary()
 val grades = child.grades.gradesSummary()
 Box(Modifier.fillMaxWidth().graphicsLayer { scaleX = scale; scaleY = scale }
  .shadow(if (selected) 18.dp else 5.dp, RoundedCornerShape(25.dp), ambientColor = Color.Black.copy(alpha = .12f))
  .clip(RoundedCornerShape(25.dp)).background(Paper)) {
  Box(Modifier.align(Alignment.TopEnd).size(150.dp).offset(x = 45.dp, y = (-60).dp).clip(CircleShape).background(Crimson50))
  Column(Modifier.fillMaxWidth()) {
   Row(Modifier.fillMaxWidth().padding(start = 19.dp, end = 19.dp, top = 18.dp, bottom = 17.dp), verticalAlignment = Alignment.CenterVertically) {
    Column(Modifier.weight(1f)) {
     Text("الطالب المحدد  •  " + (index + 1).toString().padStart(2, '0'), style = MaterialTheme.typography.labelSmall, color = Crimson700)
     Spacer(Modifier.height(7.dp))
     Text(child.fullName, style = MaterialTheme.typography.titleLarge, color = Ink900, fontWeight = FontWeight.Bold, maxLines = 2, overflow = TextOverflow.Ellipsis)
     Spacer(Modifier.height(4.dp))
     Text(child.gradeName + "  /  " + child.sectionName, style = MaterialTheme.typography.bodyMedium, color = Ink700)
     Spacer(Modifier.height(4.dp))
     Text("قيد رقم  " + child.studentNumber, style = MaterialTheme.typography.labelSmall, color = Ink500)
    }
    Box(Modifier.padding(start = 12.dp).size(62.dp).clip(RoundedCornerShape(20.dp))
     .background(Brush.linearGradient(listOf(Crimson800, Crimson600))), contentAlignment = Alignment.Center) {
     Text((index + 1).toString().padStart(2, '0'), style = MaterialTheme.typography.headlineMedium, color = OnBrand, fontWeight = FontWeight.Light)
    }
   }
   Row(Modifier.fillMaxWidth().background(Wash).padding(horizontal = 18.dp, vertical = 11.dp), horizontalArrangement = Arrangement.SpaceBetween) {
    CompactMetric("الحضور", attendance.ratePercent?.let { it.toString() + "%" } ?: "—")
    Box(Modifier.width(1.dp).height(28.dp).background(Line))
    CompactMetric("المعدل", grades.averagePercent?.let { Fmt.percent(it) } ?: "—")
    Box(Modifier.width(1.dp).height(28.dp).background(Line))
    CompactMetric("المرحلة", child.gradeName)
   }
  }
 }
}
@Composable
private fun CompactMetric(label: String, value: String) {
 Column(horizontalAlignment = Alignment.CenterHorizontally) {
  Text(value, style = MaterialTheme.typography.titleSmall, color = Ink900, fontWeight = FontWeight.SemiBold, maxLines = 1)
  Text(label, style = MaterialTheme.typography.labelSmall, color = Ink500)
 }
}

@Composable
private fun TodayFocus(child: LinkedChild, modifier: Modifier, onOpenRoute: (String) -> Unit) {
 val today = LocalDate.now()
 val record = child.attendance.orEmpty().firstOrNull { it.date.startsWith(today.toString()) }
 val weekend = Fmt.weekdayIndexSun0(today) in listOf(5, 6)
 val status = when { record?.status == "present" -> "الحضور مسجّل"; record?.status == "late" -> "حضور متأخر"; record?.status == "excused" -> "غياب بعذر"; record?.status == "absent" -> "غياب اليوم"; weekend -> "عطلة نهاية الأسبوع"; else -> "بانتظار تسجيل الحضور" }
 val accent = when { record?.status == "present" -> Positive; record?.status == "late" || record?.status == "excused" -> Caution; record?.status == "absent" -> Negative; weekend -> Ink700; else -> Crimson700 }
 val supporting = record?.reason ?: if (weekend) "لا توجد حصص دراسية اليوم" else "لم تصل بيانات الحضور لهذا اليوم بعد"
 val next = child.schedule.nextClass()
 Column(modifier) {
  Row(verticalAlignment = Alignment.CenterVertically) {
   Column(Modifier.weight(1f)) {
    Text("نظرة اليوم", style = MaterialTheme.typography.titleLarge, color = Ink900, fontWeight = FontWeight.Bold)
    Text(Fmt.fullDate(today), style = MaterialTheme.typography.bodySmall, color = Ink500)
   }
   Text("التفاصيل", style = MaterialTheme.typography.labelLarge, color = Crimson700, modifier = Modifier.clickable { onOpenRoute(Routes.Attendance) }.padding(8.dp))
  }
  Spacer(Modifier.height(12.dp))
  Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(20.dp)).background(Paper).border(1.dp, Line, RoundedCornerShape(20.dp)).padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
   Box(Modifier.width(4.dp).height(48.dp).clip(CircleShape).background(accent))
   Spacer(Modifier.width(13.dp))
   Column(Modifier.weight(1f)) {
    Text(status, style = MaterialTheme.typography.titleMedium, color = Ink900, fontWeight = FontWeight.SemiBold)
    Text(supporting, style = MaterialTheme.typography.bodySmall, color = Ink500)
   }
   Box(Modifier.size(40.dp).clip(CircleShape).background(accent.copy(alpha = .10f)), contentAlignment = Alignment.Center) {
    Icon(Icons.Outlined.EventAvailable, null, tint = accent, modifier = Modifier.size(21.dp))
   }
  }
  if (next != null) {
   Spacer(Modifier.height(10.dp))
   Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(Crimson50).clickable { onOpenRoute(Routes.Schedule) }.padding(horizontal = 15.dp, vertical = 13.dp), verticalAlignment = Alignment.CenterVertically) {
    Icon(Icons.Outlined.Schedule, null, tint = Crimson700, modifier = Modifier.size(20.dp))
    Spacer(Modifier.width(10.dp))
    Column(Modifier.weight(1f)) {
     Text("الحصة التالية", style = MaterialTheme.typography.labelSmall, color = Crimson700)
     Text(next.subject, style = MaterialTheme.typography.titleSmall, color = Ink900, maxLines = 1)
    }
    Text(Fmt.time12(next.startsAt), style = MaterialTheme.typography.titleSmall, color = Crimson700)
   }
  }
 }
}

@Composable
private fun ServicesSection(child: LinkedChild, modifier: Modifier, onOpenRoute: (String) -> Unit, onSelectTab: (AppTab) -> Unit) {
 val grades = child.grades.gradesSummary()
 val attendance = child.attendance.attendanceSummary()
 val fees = child.fees
 val today = Fmt.weekdayIndexSun0(LocalDate.now())
 val classes = child.schedule.orEmpty().count { it.weekday == today && !it.isBreak }
 Column(modifier) {
  Row(Modifier.fillMaxWidth().padding(horizontal = 20.dp), verticalAlignment = Alignment.CenterVertically) {
   Column(Modifier.weight(1f)) {
    Text("خدمات الطالب", style = MaterialTheme.typography.titleLarge, color = Ink900, fontWeight = FontWeight.Bold)
    Text("اختر القسم الذي تريد متابعته", style = MaterialTheme.typography.bodySmall, color = Ink500)
   }
   Text("عرض الكل", style = MaterialTheme.typography.labelLarge, color = Crimson700, modifier = Modifier.clickable { onOpenRoute(Routes.More) }.padding(7.dp))
  }
  Spacer(Modifier.height(13.dp))
  Column(Modifier.padding(horizontal = 20.dp).clip(RoundedCornerShape(22.dp)).background(Paper).border(1.dp, Line, RoundedCornerShape(22.dp))) {
   ServiceLine(Icons.Outlined.Grade, "النتائج الدراسية", grades.averagePercent?.let { "المعدل العام  " + Fmt.percent(it) } ?: "متابعة الدرجات والمواد", Crimson700) { onSelectTab(AppTab.Results) }
   ServiceDivider()
   ServiceLine(Icons.Outlined.EventAvailable, "الحضور والغياب", if (attendance.total == 0) "لا توجد سجلات منشورة" else (attendance.ratePercent ?: 0).toString() + "% حضور · " + attendance.absent + " غياب", Teal) { onSelectTab(AppTab.Attendance) }
   ServiceDivider()
   ServiceLine(Icons.Outlined.Payments, "الملف المالي", when { !child.canViewFees -> "غير متاح لهذا الحساب"; fees == null -> "لا توجد بيانات مالية"; fees.isFullyPaid -> "لا توجد مبالغ مستحقة"; else -> "المتبقي " + Fmt.money(fees.remainingBalance) }, Gold) { onSelectTab(AppTab.Fees) }
   ServiceDivider()
   ServiceLine(Icons.Outlined.CalendarMonth, "الجدول الدراسي", if (classes == 0) "لا توجد حصص مسجلة لهذا اليوم" else classes.toString() + " حصص دراسية اليوم", Indigo) { onOpenRoute(Routes.Schedule) }
  }
 }
}
@Composable
private fun ServiceLine(icon: androidx.compose.ui.graphics.vector.ImageVector, title: String, subtitle: String, tint: Color, onClick: () -> Unit) {
 Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 16.dp, vertical = 14.dp), verticalAlignment = Alignment.CenterVertically) {
  Box(Modifier.size(43.dp).clip(RoundedCornerShape(14.dp)).background(tint.copy(alpha = .10f)), contentAlignment = Alignment.Center) {
   Icon(icon, null, tint = tint, modifier = Modifier.size(21.dp))
  }
  Spacer(Modifier.width(13.dp))
  Column(Modifier.weight(1f)) {
   Text(title, style = MaterialTheme.typography.titleSmall, color = Ink900, fontWeight = FontWeight.SemiBold)
   Text(subtitle, style = MaterialTheme.typography.bodySmall, color = Ink500, maxLines = 1, overflow = TextOverflow.Ellipsis)
  }
  Text("‹", style = MaterialTheme.typography.titleLarge, color = Ink500)
 }
}
@Composable
private fun ServiceDivider() { Box(Modifier.fillMaxWidth().padding(start = 72.dp, end = 15.dp).height(1.dp).background(Line)) }

@Composable
private fun AttentionCard(item: AnnouncementItem, modifier: Modifier, onClick: () -> Unit) {
 Row(modifier.fillMaxWidth().clip(RoundedCornerShape(21.dp)).background(Crimson800).clickable(onClick = onClick).padding(17.dp), verticalAlignment = Alignment.CenterVertically) {
  Box(Modifier.size(43.dp).clip(RoundedCornerShape(14.dp)).background(OnBrand.copy(alpha = .13f)), contentAlignment = Alignment.Center) {
   Icon(Icons.Outlined.Campaign, null, tint = OnBrand, modifier = Modifier.size(22.dp))
  }
  Spacer(Modifier.width(12.dp))
  Column(Modifier.weight(1f)) {
   Text(if (item.priority == "urgent") "تنبيه عاجل" else "إعلان مهم", style = MaterialTheme.typography.labelSmall, color = OnBrand.copy(alpha = .76f))
   Text(item.title, style = MaterialTheme.typography.titleSmall, color = OnBrand, maxLines = 2, overflow = TextOverflow.Ellipsis)
  }
 }
}
@Composable
private fun AgendaSection(items: List<CalendarEventItem>, modifier: Modifier, onClick: () -> Unit) {
 Column(modifier) {
  Text("على التقويم", style = MaterialTheme.typography.titleLarge, color = Ink900, fontWeight = FontWeight.Bold, modifier = Modifier.padding(horizontal = 20.dp))
  Spacer(Modifier.height(12.dp))
  Column(Modifier.padding(horizontal = 20.dp).clip(RoundedCornerShape(20.dp)).background(Paper).border(1.dp, Line, RoundedCornerShape(20.dp))) {
   items.forEachIndexed { index, event ->
    if (index > 0) ServiceDivider()
    val date = Fmt.parseDate(event.startsOn)
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(15.dp), verticalAlignment = Alignment.CenterVertically) {
     Column(Modifier.width(48.dp).clip(RoundedCornerShape(12.dp)).background(Crimson50).padding(vertical = 7.dp), horizontalAlignment = Alignment.CenterHorizontally) {
      Text(date?.dayOfMonth?.toString() ?: "—", style = MaterialTheme.typography.titleMedium, color = Crimson700)
      if (date != null) Text(Fmt.monthName(date), style = MaterialTheme.typography.labelSmall, color = Crimson700)
     }
     Spacer(Modifier.width(13.dp))
     Column(Modifier.weight(1f)) {
      Text(event.title, style = MaterialTheme.typography.titleSmall, color = Ink900, maxLines = 1)
      if (date != null) Text(Fmt.relativeDay(date), style = MaterialTheme.typography.bodySmall, color = Ink500)
     }
     Icon(Icons.Outlined.AccessTime, null, tint = Ink500, modifier = Modifier.size(18.dp))
    }
   }
  }
 }
}
private fun greeting(): String {
 val hour = LocalDateTime.now().hour
 return when { hour in 5..11 -> "صباح الخير"; hour in 12..16 -> "نهارك سعيد"; else -> "مساء الخير" }
}
