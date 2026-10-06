// PROTOTYPE, throwaway. Wayfinder ticket #215 on map #206.
// Three variants of Today in Material 3, switched from the black bar at the bottom.
//   A  Paper ledger: the iOS design ported faithfully (same-paper cards, hairlines, rounded type)
//   B  Material native: stock Material 3 components wearing the brand palette
//   C  Material You: wallpaper-derived colour, ruled list, bottom app bar
// State is in memory. Nothing here is production code.
@file:OptIn(ExperimentalMaterial3Api::class, ExperimentalTextApi::class)

package co.kndev.dailyquest.prototype

import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.DarkMode
import androidx.compose.material.icons.filled.ExpandLess
import androidx.compose.material.icons.filled.ExpandMore
import androidx.compose.material.icons.filled.LightMode
import androidx.compose.material.icons.filled.LocalFireDepartment
import androidx.compose.material.icons.outlined.Circle
import androidx.compose.material3.BottomAppBar
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CheckboxDefaults
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExtendedFloatingActionButton
import androidx.compose.material3.FilledIconToggleButton
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.LargeTopAppBar
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.compositeOver
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.ExperimentalTextApi
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontVariation
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent { PrototypeApp() }
    }
}

data class Item(val title: String, val cue: String?, val streak: Int, val done: Boolean = false)

data class Brand(val paper: Color, val ink: Color, val graphite: Color, val red: Color) {
    val green = Color(0xFF52B583)
    val orange = Color(0xFFF26834)
    val hairline get() = graphite.copy(alpha = 0.2f)
}

fun brand(dark: Boolean) =
    if (dark) Brand(Color(0xFF14171C), Color(0xFFF4F6F8), Color(0xFF8A93A0), Color(0xFFF26D6D))
    else Brand(Color(0xFFFAF7F2), Color(0xFF2B3440), Color(0xFF6B7683), Color(0xFFD64545))

fun brandScheme(dark: Boolean): ColorScheme {
    val b = brand(dark)
    fun tint(c: Color, a: Float) = c.copy(alpha = a).compositeOver(b.paper)
    val base = if (dark) darkColorScheme() else lightColorScheme()
    return base.copy(
        primary = b.orange, onPrimary = Color(0xFFFAF7F2),
        primaryContainer = tint(b.orange, 0.2f), onPrimaryContainer = b.ink,
        secondary = b.green, onSecondary = b.ink,
        secondaryContainer = tint(b.green, 0.4f), onSecondaryContainer = b.ink,
        tertiary = b.green, onTertiary = b.ink,
        tertiaryContainer = tint(b.green, 0.4f), onTertiaryContainer = b.ink,
        background = b.paper, onBackground = b.ink,
        surface = b.paper, onSurface = b.ink,
        surfaceVariant = tint(b.graphite, 0.1f), onSurfaceVariant = b.graphite,
        outline = b.graphite, outlineVariant = tint(b.graphite, 0.2f),
        surfaceContainerLowest = b.paper,
        surfaceContainerLow = tint(b.graphite, 0.05f),
        surfaceContainer = tint(b.graphite, 0.08f),
        surfaceContainerHigh = tint(b.graphite, 0.11f),
        surfaceContainerHighest = tint(b.graphite, 0.14f),
        error = b.red,
    )
}

val Nunito = FontFamily(
    listOf(FontWeight.Normal, FontWeight.Medium, FontWeight.SemiBold, FontWeight.Bold).map {
        Font(R.font.nunito_variable, it, variationSettings = FontVariation.Settings(FontVariation.weight(it.weight)))
    }
)

fun roundedTypography(): Typography {
    val t = Typography()
    return Typography(
        displayLarge = t.displayLarge.copy(fontFamily = Nunito),
        displayMedium = t.displayMedium.copy(fontFamily = Nunito),
        displaySmall = t.displaySmall.copy(fontFamily = Nunito),
        headlineLarge = t.headlineLarge.copy(fontFamily = Nunito, fontWeight = FontWeight.Bold),
        headlineMedium = t.headlineMedium.copy(fontFamily = Nunito, fontWeight = FontWeight.Bold),
        headlineSmall = t.headlineSmall.copy(fontFamily = Nunito, fontWeight = FontWeight.SemiBold),
        titleLarge = t.titleLarge.copy(fontFamily = Nunito, fontWeight = FontWeight.SemiBold),
        titleMedium = t.titleMedium.copy(fontFamily = Nunito, fontWeight = FontWeight.SemiBold),
        titleSmall = t.titleSmall.copy(fontFamily = Nunito, fontWeight = FontWeight.SemiBold),
        bodyLarge = t.bodyLarge.copy(fontFamily = Nunito),
        bodyMedium = t.bodyMedium.copy(fontFamily = Nunito),
        bodySmall = t.bodySmall.copy(fontFamily = Nunito),
        labelLarge = t.labelLarge.copy(fontFamily = Nunito),
        labelMedium = t.labelMedium.copy(fontFamily = Nunito),
        labelSmall = t.labelSmall.copy(fontFamily = Nunito),
    )
}

val variantNames = listOf("A  Paper ledger", "B  Material native", "C  Material You")
val offSchedule = listOf(Item("Call family", "Sat, Sun", 3), Item("Review the week", "Sun", 0))

fun progressLabel(marked: Int, total: Int) = if (marked == total) "All $total marked" else "$marked of $total marked"

@Composable
fun PrototypeApp() {
    var variant by rememberSaveable { mutableIntStateOf(0) }
    var dark by rememberSaveable { mutableStateOf(false) }
    val due = remember {
        mutableStateListOf(
            Item("Morning walk", "7:00 AM", 12, done = true),
            Item("Read 10 pages", "9:00 PM", 4),
            Item("Drink water", null, 0),
            Item("Stretch", "6:30 PM", 2),
        )
    }
    val haptics = LocalHapticFeedback.current
    val toggle: (Int) -> Unit = { i ->
        if (!due[i].done) haptics.performHapticFeedback(HapticFeedbackType.LongPress)
        due[i] = due[i].copy(done = !due[i].done)
    }
    Column(Modifier.fillMaxSize().background(Color.Black)) {
        Box(Modifier.weight(1f)) {
            when (variant) {
                0 -> VariantA(dark, due, toggle)
                1 -> VariantB(dark, due, toggle)
                else -> VariantC(dark, due, toggle)
            }
        }
        Row(
            Modifier.fillMaxWidth().navigationBarsPadding().padding(horizontal = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            val white = IconButtonDefaults.iconButtonColors(contentColor = Color.White)
            IconButton({ variant = (variant + 2) % 3 }, colors = white) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Previous variant") }
            Text(
                "${variantNames[variant]}  ·  ${if (dark) "dark" else "light"}",
                Modifier.weight(1f),
                color = Color.White,
            )
            IconButton({ dark = !dark }, colors = white) { Icon(if (dark) Icons.Filled.LightMode else Icons.Filled.DarkMode, "Toggle dark") }
            IconButton({ variant = (variant + 1) % 3 }, colors = white) { Icon(Icons.AutoMirrored.Filled.ArrowForward, "Next variant") }
        }
    }
}

// ---------- A: Paper ledger ----------

@Composable
fun VariantA(dark: Boolean, due: List<Item>, toggle: (Int) -> Unit) {
    val b = brand(dark)
    val card = RoundedCornerShape(12.dp)
    var expanded by rememberSaveable { mutableStateOf(true) }
    MaterialTheme(colorScheme = brandScheme(dark), typography = roundedTypography()) {
        val scroll = TopAppBarDefaults.exitUntilCollapsedScrollBehavior()
        Scaffold(
            modifier = Modifier.nestedScroll(scroll.nestedScrollConnection),
            containerColor = b.paper,
            contentWindowInsets = WindowInsets.statusBars,
            topBar = {
                LargeTopAppBar(
                    title = { Text("Today", fontWeight = FontWeight.Bold) },
                    actions = { IconButton({}) { Icon(Icons.Filled.Add, "Add task") } },
                    colors = TopAppBarDefaults.largeTopAppBarColors(containerColor = b.paper, scrolledContainerColor = b.paper),
                    scrollBehavior = scroll,
                )
            },
        ) { inner ->
            LazyColumn(
                Modifier.padding(inner),
                contentPadding = PaddingValues(12.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                item {
                    Column(Modifier.fillMaxWidth().border(1.dp, b.hairline, card).padding(12.dp)) {
                        Text(progressLabel(due.count { it.done }, due.size), style = MaterialTheme.typography.titleMedium, color = b.ink)
                        Spacer(Modifier.height(8.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                            due.forEachIndexed { i, _ ->
                                Box(
                                    Modifier.weight(1f).height(8.dp).clip(CircleShape)
                                        .background(if (i < due.count { it.done }) b.green else b.graphite.copy(alpha = 0.4f))
                                )
                            }
                        }
                    }
                    Spacer(Modifier.height(4.dp))
                }
                itemsIndexed(due) { i, item ->
                    Row(
                        Modifier.fillMaxWidth().clip(card).border(1.dp, b.hairline, card).padding(horizontal = 12.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Row(
                            Modifier.weight(1f).heightIn(min = 48.dp).clickable { toggle(i) },
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Icon(
                                if (item.done) Icons.Filled.CheckCircle else Icons.Outlined.Circle,
                                if (item.done) "Completed" else "Not completed",
                                Modifier.size(28.dp),
                                tint = if (item.done) b.green else b.ink,
                            )
                            Spacer(Modifier.width(12.dp))
                            Column {
                                Text(item.title, style = MaterialTheme.typography.bodyLarge, color = b.ink)
                                item.cue?.let { Text(it, style = MaterialTheme.typography.bodySmall, color = b.graphite) }
                            }
                        }
                        if (item.streak > 0) StreakBadge(item.streak, b.green.copy(alpha = 0.4f), b.ink)
                        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, "Open task", tint = b.graphite)
                    }
                }
                item {
                    Row(
                        Modifier.fillMaxWidth().heightIn(min = 48.dp).clickable { expanded = !expanded }.padding(top = 4.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text("Not scheduled today", Modifier.weight(1f), style = MaterialTheme.typography.titleMedium, color = b.ink)
                        Icon(if (expanded) Icons.Filled.ExpandLess else Icons.Filled.ExpandMore, null, tint = b.graphite)
                    }
                }
                if (expanded) itemsIndexed(offSchedule) { _, item ->
                    Row(
                        Modifier.fillMaxWidth().dashedBorder(b.graphite.copy(alpha = 0.4f), 12.dp).padding(horizontal = 12.dp, vertical = 8.dp).heightIn(min = 48.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column(Modifier.weight(1f)) {
                            Text(item.title, style = MaterialTheme.typography.bodyLarge, color = b.graphite)
                            item.cue?.let { Text(it, style = MaterialTheme.typography.bodySmall, color = b.graphite) }
                        }
                        if (item.streak > 0) StreakBadge(item.streak, b.graphite.copy(alpha = 0.15f), b.graphite)
                        Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, "Open task", tint = b.graphite)
                    }
                }
                item { HeatmapSpecimen(b.orange, b.graphite.copy(alpha = 0.25f), b.graphite.copy(alpha = 0.08f), b.graphite, 3.dp) }
            }
        }
    }
}

// ---------- B: Material native ----------

@Composable
fun VariantB(dark: Boolean, due: List<Item>, toggle: (Int) -> Unit) {
    MaterialTheme(colorScheme = brandScheme(dark)) {
        val cs = MaterialTheme.colorScheme
        val marked = due.count { it.done }
        Scaffold(
            contentWindowInsets = WindowInsets.statusBars,
            topBar = { TopAppBar(title = { Text("Today") }) },
            floatingActionButton = {
                ExtendedFloatingActionButton(onClick = {}, icon = { Icon(Icons.Filled.Add, null) }, text = { Text("Add task") }, containerColor = cs.primary, contentColor = cs.onPrimary)
            },
        ) { inner ->
            LazyColumn(Modifier.padding(inner), contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 96.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                item {
                    Card(colors = CardDefaults.cardColors(containerColor = cs.secondaryContainer)) {
                        Column(Modifier.fillMaxWidth().padding(16.dp)) {
                            Text(progressLabel(marked, due.size), style = MaterialTheme.typography.titleMedium)
                            Spacer(Modifier.height(12.dp))
                            LinearProgressIndicator(progress = { marked / due.size.toFloat() }, Modifier.fillMaxWidth(), color = cs.secondary, trackColor = cs.surface)
                        }
                    }
                }
                itemsIndexed(due) { i, item ->
                    Card(colors = CardDefaults.cardColors(containerColor = cs.surfaceContainer)) {
                        ListItem(
                            headlineContent = { Text(item.title) },
                            supportingContent = item.cue?.let { { Text(it) } },
                            leadingContent = {
                                Checkbox(item.done, { toggle(i) }, colors = CheckboxDefaults.colors(checkedColor = cs.secondary, checkmarkColor = cs.surface))
                            },
                            trailingContent = { if (item.streak > 0) StreakBadge(item.streak, cs.secondaryContainer, cs.onSecondaryContainer) },
                            colors = ListItemDefaults.colors(containerColor = Color.Transparent),
                            modifier = Modifier.clickable {},
                        )
                    }
                }
                item { Text("Not scheduled today", Modifier.padding(top = 16.dp, bottom = 4.dp), style = MaterialTheme.typography.titleSmall, color = cs.primary) }
                itemsIndexed(offSchedule) { _, item ->
                    ListItem(
                        headlineContent = { Text(item.title, color = cs.onSurfaceVariant) },
                        supportingContent = item.cue?.let { { Text(it) } },
                        trailingContent = { if (item.streak > 0) StreakBadge(item.streak, cs.surfaceContainerHighest, cs.onSurfaceVariant) },
                        modifier = Modifier.clickable {},
                    )
                }
                item { HeatmapSpecimen(cs.primary, cs.outlineVariant, cs.surfaceContainer, cs.onSurfaceVariant, 4.dp) }
            }
        }
    }
}

// ---------- C: Material You ----------

@Composable
fun VariantC(dark: Boolean, due: List<Item>, toggle: (Int) -> Unit) {
    val context = LocalContext.current
    val scheme = when {
        Build.VERSION.SDK_INT >= 31 && dark -> dynamicDarkColorScheme(context)
        Build.VERSION.SDK_INT >= 31 -> dynamicLightColorScheme(context)
        dark -> darkColorScheme()
        else -> lightColorScheme()
    }
    MaterialTheme(colorScheme = scheme) {
        val cs = MaterialTheme.colorScheme
        val left = due.count { !it.done }
        Scaffold(
            contentWindowInsets = WindowInsets.statusBars,
            bottomBar = {
                BottomAppBar(
                    actions = { Text("Streak 12 days", Modifier.padding(start = 16.dp), style = MaterialTheme.typography.labelLarge) },
                    floatingActionButton = { FloatingActionButton({}) { Icon(Icons.Filled.Add, "Add task") } },
                    windowInsets = WindowInsets(0),
                )
            },
        ) { inner ->
            LazyColumn(Modifier.padding(inner)) {
                item {
                    Column(Modifier.fillMaxWidth().background(cs.surfaceContainer).padding(start = 24.dp, end = 24.dp, top = 32.dp, bottom = 24.dp)) {
                        Text("Today", style = MaterialTheme.typography.labelLarge, color = cs.primary)
                        Text(if (left == 0) "All marked" else "$left left", style = MaterialTheme.typography.displayMedium)
                        Spacer(Modifier.height(16.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                            due.forEachIndexed { i, _ ->
                                Box(Modifier.weight(1f).height(8.dp).clip(CircleShape).background(if (i < due.size - left) cs.primary else cs.outlineVariant))
                            }
                        }
                    }
                }
                itemsIndexed(due) { i, item ->
                    ListItem(
                        headlineContent = { Text(item.title) },
                        supportingContent = {
                            Text(listOfNotNull(item.cue, if (item.streak > 0) "${item.streak} day streak" else null).joinToString("  ·  ").ifEmpty { "No streak yet" })
                        },
                        trailingContent = {
                            FilledIconToggleButton(item.done, { toggle(i) }) { if (item.done) Icon(Icons.Filled.Check, "Completed") }
                        },
                        modifier = Modifier.clickable {},
                    )
                    HorizontalDivider(Modifier.padding(start = 16.dp))
                }
                item { Text("Not scheduled today", Modifier.padding(start = 16.dp, top = 24.dp, bottom = 4.dp), style = MaterialTheme.typography.labelLarge, color = cs.onSurfaceVariant) }
                itemsIndexed(offSchedule) { _, item ->
                    ListItem(
                        headlineContent = { Text(item.title, color = cs.onSurfaceVariant) },
                        supportingContent = { Text(listOfNotNull(item.cue, if (item.streak > 0) "${item.streak} day streak" else null).joinToString("  ·  ")) },
                        modifier = Modifier.clickable {},
                    )
                    HorizontalDivider(Modifier.padding(start = 16.dp))
                }
                item { Box(Modifier.padding(16.dp)) { HeatmapSpecimen(cs.primary, cs.outlineVariant, cs.surfaceContainerHigh, cs.onSurfaceVariant, 8.dp) } }
            }
        }
    }
}

// ---------- shared specimens ----------

@Composable
fun StreakBadge(streak: Int, fill: Color, content: Color) {
    Row(Modifier.clip(CircleShape).background(fill).padding(horizontal = 8.dp, vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(Icons.Filled.LocalFireDepartment, null, Modifier.size(14.dp), tint = content)
        Spacer(Modifier.width(2.dp))
        Text("$streak", style = MaterialTheme.typography.labelMedium, color = content)
    }
}

@Composable
fun HeatmapSpecimen(done: Color, missed: Color, unscheduled: Color, label: Color, corner: Dp) {
    Column(Modifier.padding(top = 16.dp)) {
        Text("Heatmap (from Task detail)", style = MaterialTheme.typography.labelMedium, color = label)
        Spacer(Modifier.height(8.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(3.dp)) {
            repeat(17) { week ->
                Column(verticalArrangement = Arrangement.spacedBy(3.dp)) {
                    repeat(7) { day ->
                        val state = (week * 7 + day * 3 + week * day) % 5
                        Box(Modifier.size(16.dp).clip(RoundedCornerShape(corner)).background(if (day == 2 || day == 5) unscheduled else if (state < 3) done else missed))
                    }
                }
            }
        }
    }
}

fun Modifier.dashedBorder(color: Color, radius: Dp) = drawBehind {
    drawRoundRect(
        color,
        style = Stroke(1.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 4.dp.toPx()))),
        cornerRadius = CornerRadius(radius.toPx()),
    )
}
