package sd.alumrabi.parent.ui.theme

import androidx.compose.ui.graphics.Color

// Forest & Paper: an academic identity built on evergreen, warm paper and restrained brass.
// Keep the historical Crimson* names as compatibility aliases for existing UI components.

private fun themed(light: Long, dark: Long): Color = Color(if (ThemeState.dark) dark else light)

// Brand scale — deep evergreen replaces the old saturated crimson.
val Crimson900 = Color(0xFF153B34)
val Crimson800 = Color(0xFF1D4D43)
val Crimson600 = Color(0xFF2F6B5B)
val Crimson500 = Color(0xFF4B8876)
val CrimsonHeaderMid = Color(0xFF24594D)
val Crimson700: Color get() = themed(0xFF2C6254, 0xFF91C8B5)
val Crimson100: Color get() = themed(0xFFE2EEE8, 0xFF263D35)
val Crimson50: Color get() = themed(0xFFF1F7F3, 0xFF1C2B25)

// Warm neutral foundation.
val Ink900: Color get() = themed(0xFF202923, 0xFFF0F4F0)
val Ink700: Color get() = themed(0xFF4D5A51, 0xFFCDD6CF)
val Ink500: Color get() = themed(0xFF748078, 0xFFA5B0A8)
val Line: Color get() = themed(0xFFE2E8E1, 0xFF334139)
val LineStrong: Color get() = themed(0xFFC7D2C8, 0xFF4B5B50)
val Canvas: Color get() = themed(0xFFF5F5EF, 0xFF121A16)
val Paper: Color get() = themed(0xFFFFFEFC, 0xFF1C2721)
val Wash: Color get() = themed(0xFFEDF1EA, 0xFF27332C)
val OnBrand = Color(0xFFFFFFFF)

// Status colors remain semantically distinct from the brand.
val Positive: Color get() = themed(0xFF26734D, 0xFF79C99F)
val PositiveBg: Color get() = themed(0xFFE6F2E9, 0xFF1B3829)
val Caution: Color get() = themed(0xFF8C631E, 0xFFE0B45C)
val CautionBg: Color get() = themed(0xFFF8F0DF, 0xFF3A2F1C)
val Negative: Color get() = themed(0xFFB42332, 0xFFF18A93)
val NegativeBg: Color get() = themed(0xFFFBEAEC, 0xFF48242A)

// Data visualization colors: calm and distinguishable, never used as decorative confetti.
val Teal: Color get() = themed(0xFF397C75, 0xFF80C8BF)
val TealBg: Color get() = themed(0xFFE4F1EE, 0xFF193632)
val Indigo: Color get() = themed(0xFF526A8C, 0xFF9CB5DC)
val IndigoBg: Color get() = themed(0xFFE9EDF4, 0xFF222D40)
val Gold: Color get() = themed(0xFF96703A, 0xFFD7B46E)
val GoldBg: Color get() = themed(0xFFF6F0E4, 0xFF352B1C)
