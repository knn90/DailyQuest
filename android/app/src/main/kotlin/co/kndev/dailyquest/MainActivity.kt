package co.kndev.dailyquest

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import co.kndev.dailyquest.core.ui.designsystem.DailyQuestTheme
import co.kndev.dailyquest.navigation.DailyQuestNavDisplay
import dagger.hilt.android.AndroidEntryPoint

@AndroidEntryPoint
class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        setContent {
            DailyQuestTheme {
                DailyQuestNavDisplay()
            }
        }
    }
}
